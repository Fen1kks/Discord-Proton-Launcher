[CmdletBinding()]
param(
    [switch]$CheckOnly,
    [switch]$ForceBuild,
    [string]$RepositoryPath,
    [string]$UpstreamRemote,
    [string]$UpstreamBranch
)

Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'
# Sync-PnpmVersion handles the pinned version. Without this, pnpm rewrites pnpm-lock.yaml, or fails with
# --frozen-lockfile, whenever Equicord bumps packageManager without updating the lockfile.
$env:pnpm_config_pm_on_fail = 'ignore'

$scriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$repoPath = $null
$upstreamRemoteName = $null
$upstreamBranchName = $null
$vpnScriptPath = Join-Path $scriptRoot 'vpn_sync.ps1'
$dataRoot = if ($env:DISCORD_PROTON_DATA_ROOT) { $env:DISCORD_PROTON_DATA_ROOT } else { $scriptRoot }
$statePath = Join-Path $dataRoot 'launcher-state.json'
$configPath = Join-Path $dataRoot 'launcher-config.json'
$logDirectory = Join-Path $dataRoot 'logs'
$transcriptStarted = $false
$mutex = $null
$mutexAcquired = $false
$discordManaged = $false
$exitCode = 0
$failureMessage = $null
$logPath = $null
$syncWarning = $null

function Show-LauncherFailureDialog {
    param(
        [Parameter(Mandatory = $true)][string]$Title,
        [Parameter(Mandatory = $true)][string]$Message,
        [string]$LogPath = $null
    )

    if ($env:DISCORD_LAUNCHER_NO_DIALOG -or $env:CI) {
        return
    }

    $dialogText = "Baslatici bir hata nedeniyle tamamlanamadi:`n`n$Message"
    $hasLog = ($LogPath -and (Test-Path -LiteralPath $LogPath -PathType Leaf))
    if ($hasLog) {
        $dialogText += "`n`nAyrintili hata gunlugunu (log) Not Defteri ile acmak ister misiniz?"
    }

    try {
        Add-Type -AssemblyName System.Windows.Forms -ErrorAction Stop
        $buttons = if ($hasLog) {
            [System.Windows.Forms.MessageBoxButtons]::YesNo
        } else {
            [System.Windows.Forms.MessageBoxButtons]::OK
        }

        $result = [System.Windows.Forms.MessageBox]::Show(
            $dialogText,
            $Title,
            $buttons,
            [System.Windows.Forms.MessageBoxIcon]::Error
        )

        if ($result -eq [System.Windows.Forms.DialogResult]::Yes -and $hasLog) {
            Start-Process -FilePath 'notepad.exe' -ArgumentList $LogPath
        }
    }
    catch {
        try {
            $wshell = New-Object -ComObject WScript.Shell
            $btnType = if ($hasLog) { 4 } else { 0 }
            $res = $wshell.Popup($dialogText, 0, $Title, $btnType + 16)
            if ($res -eq 6 -and $hasLog) {
                Start-Process -FilePath 'notepad.exe' -ArgumentList $LogPath
            }
        }
        catch { }
    }
}

function Write-Step {
    param([string]$Message)
    Write-Host "`n==> $Message" -ForegroundColor Cyan
}

function Limit-LauncherLogs {
    param(
        [int]$Maximum = 5,
        [int]$ReservedSlots = 0
    )

    if (-not (Test-Path -LiteralPath $logDirectory -PathType Container)) {
        return
    }

    $keepExisting = [Math]::Max(0, $Maximum - $ReservedSlots)
    $oldLogs = @(Get-ChildItem -LiteralPath $logDirectory -File -Filter 'launcher-*.log' -ErrorAction SilentlyContinue |
        Sort-Object LastWriteTimeUtc -Descending |
        Select-Object -Skip $keepExisting)

    foreach ($oldLog in $oldLogs) {
        try {
            Remove-Item -LiteralPath $oldLog.FullName -Force -ErrorAction Stop
        }
        catch {
            Write-Warning "Eski log silinemedi: $($oldLog.FullName)"
        }
    }
}

function Invoke-External {
    param(
        [Parameter(Mandatory = $true)][string]$Command,
        [string[]]$Arguments = @(),
        [string]$WorkingDirectory = $null
    )

    $display = @($Command) + $Arguments
    Write-Host ("> " + ($display -join ' ')) -ForegroundColor DarkGray

    if ($WorkingDirectory) {
        Push-Location -LiteralPath $WorkingDirectory
    }

    try {
        & $Command @Arguments
        $nativeExitCode = $LASTEXITCODE
        if ($nativeExitCode -ne 0) {
            throw "Komut basarisiz oldu (cikis kodu $nativeExitCode): $Command"
        }
    }
    finally {
        if ($WorkingDirectory) {
            Pop-Location
        }
    }
}

function Get-ExternalOutput {
    param(
        [Parameter(Mandatory = $true)][string]$Command,
        [string[]]$Arguments = @(),
        [string]$WorkingDirectory = $null
    )

    if ($WorkingDirectory) {
        Push-Location -LiteralPath $WorkingDirectory
    }

    try {
        # With 'Stop', Windows PowerShell 5.1 turns any redirected stderr line, even a warning, into a fatal error.
        $ErrorActionPreference = 'Continue'
        $stdout, $stderr = @(& $Command @Arguments 2>&1).Where({ $_ -isnot [Management.Automation.ErrorRecord] }, 'Split')
        $nativeExitCode = $LASTEXITCODE
        if ($nativeExitCode -ne 0) {
            throw "Komut basarisiz oldu (cikis kodu $nativeExitCode): $Command $($Arguments -join ' ') $($stderr -join ' ')".Trim()
        }
        return (($stdout | Out-String).Trim())
    }
    finally {
        if ($WorkingDirectory) {
            Pop-Location
        }
    }
}

function Sync-PnpmVersion {
    $packageJson = Get-Content -LiteralPath (Join-Path $repoPath 'package.json') -Raw | ConvertFrom-Json
    if ([string]$packageJson.packageManager -notmatch '^pnpm@([^+]+)') {
        return
    }
    $requiredVersion = $Matches[1].Trim()
    $installedVersion = Get-ExternalOutput -Command 'pnpm.cmd' -Arguments @('--version')
    if ($installedVersion -eq $requiredVersion) {
        return
    }
    Write-Host "pnpm $installedVersion kurulu, Equicord $requiredVersion istiyor; guncelleniyor." -ForegroundColor Yellow
    Invoke-External -Command 'npm.cmd' -Arguments @('install', '-g', "pnpm@$requiredVersion")
}

function Assert-RepositoryReady {
    param([Parameter(Mandatory = $true)][string]$RepositoryPath)

    foreach ($operation in @('rebase-merge', 'rebase-apply', 'MERGE_HEAD', 'CHERRY_PICK_HEAD', 'REVERT_HEAD', 'sequencer')) {
        $operationPath = Get-ExternalOutput -Command 'git.exe' -Arguments @('rev-parse', '--git-path', $operation) -WorkingDirectory $RepositoryPath
        if (-not [IO.Path]::IsPathRooted($operationPath)) {
            $operationPath = Join-Path $RepositoryPath $operationPath
        }
        if (Test-Path -LiteralPath $operationPath) {
            throw "Equicord deposunda tamamlanmamis Git islemi var: $operation. Depoda git status ile durumu inceleyip islemi tamamlayin veya iptal edin; sonra launcher'i tekrar calistirin."
        }
    }

    $conflicts = Get-ExternalOutput -Command 'git.exe' -Arguments @('diff', '--name-only', '--diff-filter=U') -WorkingDirectory $RepositoryPath
    if (-not [string]::IsNullOrWhiteSpace($conflicts)) {
        throw "Equicord deposunda cozulmemis dosya cakismalari var. Git cakismalarini cozup launcher'i tekrar calistirin."
    }
}

function Save-LauncherConfig {
    param([Parameter(Mandatory = $true)]$Config)

    $temporaryPath = "$configPath.tmp.$([guid]::NewGuid().ToString('N'))"
    $json = $Config | ConvertTo-Json -Depth 10
    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)

    try {
        [System.IO.File]::WriteAllText($temporaryPath, $json, $utf8NoBom)
        $null = Get-Content -LiteralPath $temporaryPath -Raw | ConvertFrom-Json
        Move-Item -LiteralPath $temporaryPath -Destination $configPath -Force
    }
    finally {
        if (Test-Path -LiteralPath $temporaryPath) {
            Remove-Item -LiteralPath $temporaryPath -Force -ErrorAction SilentlyContinue
        }
    }
}

function Get-LauncherConfig {
    if (-not [string]::IsNullOrWhiteSpace($RepositoryPath)) {
        return [pscustomobject]@{
            RepositoryPath = $RepositoryPath
            UpstreamRemote = $(if ([string]::IsNullOrWhiteSpace($UpstreamRemote)) { 'upstream' } else { $UpstreamRemote })
            UpstreamBranch = $(if ([string]::IsNullOrWhiteSpace($UpstreamBranch)) { 'main' } else { $UpstreamBranch })
        }
    }

    if (Test-Path -LiteralPath $configPath -PathType Leaf) {
        try {
            $saved = Get-Content -LiteralPath $configPath -Raw | ConvertFrom-Json
            $savedPath = if ($saved.PSObject.Properties['RepositoryPath']) { [string]$saved.RepositoryPath } else { '' }
            $savedRemote = if ($saved.PSObject.Properties['UpstreamRemote']) { [string]$saved.UpstreamRemote } else { 'upstream' }
            $savedBranch = if ($saved.PSObject.Properties['UpstreamBranch']) { [string]$saved.UpstreamBranch } else { 'main' }
            if ([string]::IsNullOrWhiteSpace($savedPath)) {
                throw 'RepositoryPath bos.'
            }
            return [pscustomobject]@{
                RepositoryPath = $savedPath
                UpstreamRemote = $savedRemote
                UpstreamBranch = $savedBranch
            }
        }
        catch {
            throw "launcher-config.json okunamadi. Dosyayi silip tekrar deneyin: $($_.Exception.Message)"
        }
    }

    Write-Host ''
    Write-Host 'Ilk kurulum: Equicord kaynak kodu ayarlari' -ForegroundColor Yellow
    Write-Host 'Bu bilgiler launcher-config.json dosyasina kaydedilecek.'
    $enteredPath = (Read-Host 'Equicord Git deposunun tam yolu').Trim().Trim('"')
    $enteredRemote = (Read-Host 'Upstream remote adi [upstream]').Trim()
    $enteredBranch = (Read-Host 'Upstream branch adi [main]').Trim()
    if ([string]::IsNullOrWhiteSpace($enteredRemote)) { $enteredRemote = 'upstream' }
    if ([string]::IsNullOrWhiteSpace($enteredBranch)) { $enteredBranch = 'main' }
    if ([string]::IsNullOrWhiteSpace($enteredPath)) {
        throw 'Equicord repo yolu bos birakilamaz.'
    }
    $enteredPath = [System.IO.Path]::GetFullPath($enteredPath)
    if (-not (Test-Path -LiteralPath (Join-Path $enteredPath '.git') -PathType Container) -or
        -not (Test-Path -LiteralPath (Join-Path $enteredPath 'package.json') -PathType Leaf)) {
        throw "Gecerli bir Equicord Git deposu bulunamadi: $enteredPath"
    }

    $newConfig = [pscustomobject]@{
        RepositoryPath = $enteredPath
        UpstreamRemote = $enteredRemote
        UpstreamBranch = $enteredBranch
    }
    Save-LauncherConfig -Config $newConfig
    return $newConfig
}

function Get-LauncherState {
    if (-not (Test-Path -LiteralPath $statePath -PathType Leaf)) {
        return [pscustomobject]@{
            Version = 1
            LastSuccessfulBuildHead = $null
            LastSuccessfulBuildUtc = $null
            LastDiscordExePath = $null
        }
    }

    try {
        return (Get-Content -LiteralPath $statePath -Raw | ConvertFrom-Json)
    }
    catch {
        Write-Warning "Durum dosyasi okunamadi; yeni durum olusturulacak: $($_.Exception.Message)"
        return [pscustomobject]@{
            Version = 1
            LastSuccessfulBuildHead = $null
            LastSuccessfulBuildUtc = $null
            LastDiscordExePath = $null
        }
    }
}

function Save-LauncherState {
    param([Parameter(Mandatory = $true)]$State)

    $temporaryPath = "$statePath.tmp.$([guid]::NewGuid().ToString('N'))"
    $json = $State | ConvertTo-Json -Depth 10
    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)

    try {
        [System.IO.File]::WriteAllText($temporaryPath, $json, $utf8NoBom)
        $null = Get-Content -LiteralPath $temporaryPath -Raw | ConvertFrom-Json
        Move-Item -LiteralPath $temporaryPath -Destination $statePath -Force
    }
    finally {
        if (Test-Path -LiteralPath $temporaryPath) {
            Remove-Item -LiteralPath $temporaryPath -Force -ErrorAction SilentlyContinue
        }
    }
}

function Stop-Discord {
    $processes = @(Get-Process -Name 'Discord' -ErrorAction SilentlyContinue)
    if ($processes.Count -eq 0) {
        return
    }

    Write-Host "Discord kapatiliyor..."
    foreach ($process in $processes) {
        try { $null = $process.CloseMainWindow() } catch { }
    }

    try {
        $processes | Wait-Process -Timeout 5 -ErrorAction Stop
    }
    catch { }

    $remaining = @(Get-Process -Name 'Discord' -ErrorAction SilentlyContinue)
    if ($remaining.Count -gt 0) {
        $remaining | Stop-Process -Force -ErrorAction SilentlyContinue
        Start-Sleep -Milliseconds 500
    }
}

function Get-LatestDiscordApp {
    $discordDirectory = Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'Discord'
    if (-not (Test-Path -LiteralPath $discordDirectory -PathType Container)) {
        throw "Discord klasoru bulunamadi: $discordDirectory"
    }

    $candidates = foreach ($directory in Get-ChildItem -LiteralPath $discordDirectory -Directory -Filter 'app-*' -ErrorAction SilentlyContinue) {
        $discordExe = Join-Path $directory.FullName 'Discord.exe'
        if (-not (Test-Path -LiteralPath $discordExe -PathType Leaf)) {
            continue
        }

        $hasAsar = (Test-Path -LiteralPath (Join-Path $directory.FullName 'resources\app.asar')) -or
            (Test-Path -LiteralPath (Join-Path $directory.FullName 'resources\_app.asar'))
        if (-not $hasAsar) {
            continue
        }

        $versionText = $directory.Name.Substring(4)
        $parsedVersion = New-Object System.Version(0, 0)
        if (-not [System.Version]::TryParse($versionText, [ref]$parsedVersion)) {
            $parsedVersion = New-Object System.Version(0, 0)
        }

        [pscustomobject]@{
            Directory = $directory.FullName
            DiscordExe = $discordExe
            Version = $parsedVersion
            LastWriteTime = $directory.LastWriteTimeUtc
        }
    }

    $latest = $candidates | Sort-Object -Property @{ Expression = 'Version'; Descending = $true }, @{ Expression = 'LastWriteTime'; Descending = $true } | Select-Object -First 1
    if (-not $latest) {
        throw "Calisabilir bir Discord app-* klasoru bulunamadi."
    }

    return $latest
}

function Test-EquicordInjection {
    param([Parameter(Mandatory = $true)][string]$DiscordAppDirectory)

    $indexPath = Join-Path $DiscordAppDirectory 'resources\app.asar\index.js'
    if (-not (Test-Path -LiteralPath $indexPath -PathType Leaf)) {
        return $false
    }

    $patcherPath = (Join-Path $repoPath 'dist\desktop\patcher.js').Replace('\', '\\')
    $content = Get-Content -LiteralPath $indexPath -Raw -ErrorAction SilentlyContinue
    return ($null -ne $content -and $content.IndexOf($patcherPath, [System.StringComparison]::OrdinalIgnoreCase) -ge 0)
}

function Repair-EquicordInjection {
    param([Parameter(Mandatory = $true)][string]$DiscordAppDirectory)

    if (Test-EquicordInjection -DiscordAppDirectory $DiscordAppDirectory) {
        Write-Host "Equicord enjeksiyonu guncel." -ForegroundColor Green
        return
    }

    Write-Host "Equicord enjeksiyonu eksik veya eski; onariliyor..." -ForegroundColor Yellow
    Invoke-External -Command 'pnpm.cmd' -Arguments @('inject') -WorkingDirectory $repoPath

    if (-not (Test-EquicordInjection -DiscordAppDirectory $DiscordAppDirectory)) {
        throw "Equicord enjeksiyonu dogrulanamadi: $DiscordAppDirectory"
    }
}

function Invoke-VpnSync {
    param([Parameter(Mandatory = $true)][string]$DiscordExePath)

    if (-not (Test-Path -LiteralPath $vpnScriptPath -PathType Leaf)) {
        throw "VPN betigi bulunamadi: $vpnScriptPath"
    }

    & $vpnScriptPath -DiscordExePath $DiscordExePath
}

function Wait-ForDiscordExecutable {
    param([int]$TimeoutSeconds = 60)

    $deadline = [DateTime]::UtcNow.AddSeconds($TimeoutSeconds)
    while ([DateTime]::UtcNow -lt $deadline) {
        $processes = @(Get-Process -Name 'Discord' -ErrorAction SilentlyContinue)
        foreach ($process in $processes) {
            try {
                if ($process.Path -and (Test-Path -LiteralPath $process.Path -PathType Leaf)) {
                    return $process.Path
                }
            }
            catch { }
        }
        Start-Sleep -Milliseconds 250
    }

    throw "Discord $TimeoutSeconds saniye icinde baslamadi."
}

function Assert-DiscordUpdaterReachable {
    param(
        [Parameter(Mandatory = $true)][DateTime]$SinceUtc,
        [int]$TimeoutSeconds = 30,
        [string]$LogPath = (Join-Path ([Environment]::GetFolderPath('ApplicationData')) 'discord\logs\Discord_updater_rCURRENT.log')
    )

    # A running Discord.exe is not proof of a working route: when its traffic
    # bypasses the tunnel, it stays on the splash screen retrying updates.
    $pattern = '(?m)^\[(?<time>\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}\.\d+ [+-]\d{2}:\d{2})\] (?<level>[A-Z]+) (?<body>[^\r\n]*)'
    $deadline = [DateTime]::UtcNow.AddSeconds($TimeoutSeconds)
    while ([DateTime]::UtcNow -lt $deadline) {
        $text = $null
        if (Test-Path -LiteralPath $LogPath -PathType Leaf) {
            try {
                $stream = New-Object System.IO.FileStream($LogPath, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, ([System.IO.FileShare]::ReadWrite -bor [System.IO.FileShare]::Delete))
                $reader = New-Object System.IO.StreamReader($stream)
                try { $text = $reader.ReadToEnd() } finally { $reader.Dispose() }
            }
            catch { }
        }

        if ($text) {
            foreach ($match in [regex]::Matches($text, $pattern)) {
                $time = [DateTimeOffset]::ParseExact($match.Groups['time'].Value, 'yyyy-MM-dd HH:mm:ss.FFFFFFF zzz', [System.Globalization.CultureInfo]::InvariantCulture)
                if ($time.UtcDateTime -lt $SinceUtc) {
                    continue
                }
                $body = $match.Groups['body'].Value
                if ($body -match 'Update to latest complete') {
                    return
                }
                if ($match.Groups['level'].Value -eq 'ERROR' -and $body -match 'Failed \d+:.*(hyper::Error\(Connect|ConnectionReset|ConnectionRefused|TimedOut)') {
                    throw "Discord guncelleme sunucusuna ulasamadi; Discord trafigi Proton VPN tunelinden gecmiyor. Proton VPN'de baglantiyi kesip yeniden baglanin ve baslaticiyi tekrar calistirin."
                }
            }
        }
        Start-Sleep -Milliseconds 500
    }
    Write-Warning "Discord updater sonucu $TimeoutSeconds saniye icinde logda gorulmedi; VPN rotasi dogrulanamadi."
}

function Start-DiscordThroughUpdater {
    $updateExe = Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'Discord\Update.exe'
    if (-not (Test-Path -LiteralPath $updateExe -PathType Leaf)) {
        throw "Discord Update.exe bulunamadi: $updateExe"
    }

    Start-Process -FilePath $updateExe -ArgumentList @('--processStart', 'Discord.exe') -WindowStyle Hidden
}

function Sync-Upstream {
    $upstreamRef = "$upstreamRemoteName/$upstreamBranchName"
    try {
        Invoke-External -Command 'git.exe' -Arguments @('fetch', '--no-tags', '--prune', $upstreamRemoteName) -WorkingDirectory $repoPath | Out-Host
    }
    catch {
        return "Upstream alinamadi; mevcut kodla devam edildi. ($($_.Exception.Message))"
    }

    # Equicord stays pristine upstream; own plugins live in the ignored src\userplugins, so only fast-forward.
    try {
        Invoke-External -Command 'git.exe' -Arguments @('merge', '--ff-only', '--autostash', $upstreamRef) -WorkingDirectory $repoPath | Out-Host
        return $null
    }
    catch {
        return "$upstreamRef ileri sarilamadi (yerel commit var); Discord onceki kodla baslatildi. Equicord deposunda 'git reset --hard $upstreamRef' ile orijinale donun."
    }
}

function Get-UserPluginsState {
    $userPluginsPath = Join-Path $repoPath 'src\userplugins'
    if (-not (Test-Path -LiteralPath $userPluginsPath -PathType Container)) {
        return $null
    }

    # src\userplugins is ignored by the Equicord repo, so its own repo or file times must feed the build check.
    if (Test-Path -LiteralPath (Join-Path $userPluginsPath '.git')) {
        return [pscustomobject]@{
            Fingerprint = Get-ExternalOutput -Command 'git.exe' -Arguments @('rev-parse', 'HEAD') -WorkingDirectory $userPluginsPath
            Status = Get-ExternalOutput -Command 'git.exe' -Arguments @('status', '--porcelain=v1', '--untracked-files=all') -WorkingDirectory $userPluginsPath
        }
    }

    $newest = Get-ChildItem -LiteralPath $userPluginsPath -File -Recurse -ErrorAction SilentlyContinue |
        Sort-Object LastWriteTimeUtc -Descending |
        Select-Object -First 1
    return [pscustomobject]@{
        Fingerprint = $(if ($newest) { "mtime:$($newest.LastWriteTimeUtc.Ticks)" } else { 'empty' })
        Status = ''
    }
}

function Show-LauncherWarningDialog {
    param([Parameter(Mandatory = $true)][string]$Message)

    if ($env:DISCORD_LAUNCHER_NO_DIALOG -or $env:CI) {
        return
    }
    try {
        $null = (New-Object -ComObject WScript.Shell).Popup($Message, 30, 'Equicord Launcher - Uyari', 48)
    }
    catch {
        Write-Warning "Uyari penceresi gosterilemedi: $($_.Exception.Message)"
    }
}

try {
    New-Item -ItemType Directory -Path $logDirectory -Force | Out-Null
    Limit-LauncherLogs -Maximum 5 -ReservedSlots 1
    $logPath = Join-Path $logDirectory ("launcher-{0}.log" -f (Get-Date -Format 'yyyyMMdd-HHmmssfff'))
    try {
        Start-Transcript -Path $logPath | Out-Null
        $transcriptStarted = $true
    }
    catch {
        Write-Warning "Log baslatilamadi: $($_.Exception.Message)"
    }

    $createdNew = $false
    $mutex = New-Object System.Threading.Mutex($true, 'Local\DiscordProtonLauncher-DeveloperEquicord', [ref]$createdNew)
    if (-not $createdNew) {
        try { $mutexAcquired = $mutex.WaitOne(0) } catch [System.Threading.AbandonedMutexException] { $mutexAcquired = $true }
        if (-not $mutexAcquired) {
            throw "Equicord Launcher zaten calisiyor."
        }
    }
    else {
        $mutexAcquired = $true
    }

    Write-Step "Ortam kontrol ediliyor"
    foreach ($commandName in @('git.exe', 'pnpm.cmd', 'npm.cmd')) {
        if (-not (Get-Command $commandName -ErrorAction SilentlyContinue)) {
            throw "Gerekli komut bulunamadi: $commandName"
        }
    }

    $launcherConfig = Get-LauncherConfig
    $repoPath = [System.IO.Path]::GetFullPath([string]$launcherConfig.RepositoryPath)
    $upstreamRemoteName = [string]$launcherConfig.UpstreamRemote
    $upstreamBranchName = [string]$launcherConfig.UpstreamBranch
    if (-not (Test-Path -LiteralPath (Join-Path $repoPath '.git') -PathType Container)) {
        throw "Equicord Git deposu bulunamadi: $repoPath"
    }
    if (-not (Test-Path -LiteralPath (Join-Path $repoPath 'package.json') -PathType Leaf)) {
        throw "Equicord package.json bulunamadi: $repoPath"
    }
    $upstreamUrl = Get-ExternalOutput -Command 'git.exe' -Arguments @('remote', 'get-url', $upstreamRemoteName) -WorkingDirectory $repoPath
    Write-Host "Equicord repo: $repoPath"
    Write-Host "Upstream: $upstreamRemoteName/$upstreamBranchName ($upstreamUrl)"

    Assert-RepositoryReady -RepositoryPath $repoPath

    $initialDiscord = Get-LatestDiscordApp
    Write-Host "Discord: $($initialDiscord.Version) - $($initialDiscord.DiscordExe)"

    if ($CheckOnly) {
        Write-Host "Git, pnpm, Discord ve betik yollari gecerli." -ForegroundColor Green
        Write-Host ("Equicord enjeksiyonu: " + $(if (Test-EquicordInjection $initialDiscord.Directory) { 'gecerli' } else { 'onarim gerekli' }))
        & $vpnScriptPath -DiscordExePath $initialDiscord.DiscordExe -WhatIf
        Write-Host "Kontrol tamamlandi; hicbir uygulama veya ayar degistirilmedi." -ForegroundColor Green
        return
    }

    Write-Step "Discord kapatiliyor"
    Stop-Discord
    $discordManaged = $true

    Write-Step "Equicord upstream ile esleniyor"
    $syncWarning = Sync-Upstream
    if ($syncWarning) {
        Write-Warning $syncWarning
    }

    $buildFingerprint = Get-ExternalOutput -Command 'git.exe' -Arguments @('rev-parse', 'HEAD') -WorkingDirectory $repoPath
    $workingTreeStatus = Get-ExternalOutput -Command 'git.exe' -Arguments @('status', '--porcelain=v1', '--untracked-files=all') -WorkingDirectory $repoPath
    $userPlugins = Get-UserPluginsState
    if ($userPlugins) {
        $buildFingerprint += "+userplugins:$($userPlugins.Fingerprint)"
        $workingTreeStatus = ($workingTreeStatus + "`n" + $userPlugins.Status).Trim()
    }
    $state = Get-LauncherState
    $patcherArtifact = Join-Path $repoPath 'dist\desktop\patcher.js'
    $needsBuild = $ForceBuild -or
        ($state.LastSuccessfulBuildHead -ne $buildFingerprint) -or
        (-not [string]::IsNullOrWhiteSpace($workingTreeStatus)) -or
        (-not (Test-Path -LiteralPath $patcherArtifact -PathType Leaf))

    Write-Step "pnpm surumu kontrol ediliyor"
    Sync-PnpmVersion

    Write-Step "Derleme kontrol ediliyor"
    if ($needsBuild) {
        if (-not [string]::IsNullOrWhiteSpace($workingTreeStatus)) {
            Write-Warning "Calisma agaci temiz degil; yerel degisikliklerin derlemeye alinacak."
        }
        Invoke-External -Command 'pnpm.cmd' -Arguments @('install', '--frozen-lockfile') -WorkingDirectory $repoPath
        Invoke-External -Command 'pnpm.cmd' -Arguments @('build') -WorkingDirectory $repoPath
        if (-not (Test-Path -LiteralPath $patcherArtifact -PathType Leaf)) {
            throw "Build tamamlandi ancak patcher.js bulunamadi."
        }
        $state.LastSuccessfulBuildHead = $buildFingerprint
        $state.LastSuccessfulBuildUtc = [DateTime]::UtcNow.ToString('o')
        Save-LauncherState -State $state
        Write-Host "Build basarili." -ForegroundColor Green
    }
    else {
        Write-Host "Kaynak kod degismedi; onceki basarili build kullaniliyor." -ForegroundColor Green
    }

    $initialDiscord = Get-LatestDiscordApp
    Write-Step "Equicord enjeksiyonu kontrol ediliyor"
    Repair-EquicordInjection -DiscordAppDirectory $initialDiscord.Directory

    Write-Step "Proton VPN split tunneling esleniyor"
    Invoke-VpnSync -DiscordExePath $initialDiscord.DiscordExe

    Write-Step "Discord updater uzerinden baslatiliyor"
    $launchStartedUtc = [DateTime]::UtcNow
    Start-DiscordThroughUpdater
    $actualDiscordExe = Wait-ForDiscordExecutable
    $actualDiscordDirectory = Split-Path -Parent $actualDiscordExe
    $pathChanged = -not [string]::Equals($actualDiscordExe, $initialDiscord.DiscordExe, [System.StringComparison]::OrdinalIgnoreCase)
    $injectionChanged = -not (Test-EquicordInjection -DiscordAppDirectory $actualDiscordDirectory)

    if ($pathChanged -or $injectionChanged) {
        Write-Host "Updater yeni veya enjeksiyonsuz bir Discord surumu baslatti; onarim yapiliyor..." -ForegroundColor Yellow
        Stop-Discord
        Repair-EquicordInjection -DiscordAppDirectory $actualDiscordDirectory
        Invoke-VpnSync -DiscordExePath $actualDiscordExe
        $launchStartedUtc = [DateTime]::UtcNow
        Start-Process -FilePath $actualDiscordExe -WorkingDirectory $actualDiscordDirectory
        $null = Wait-ForDiscordExecutable -TimeoutSeconds 30
    }

    Write-Step "Discord baglantisi dogrulaniyor"
    Assert-DiscordUpdaterReachable -SinceUtc $launchStartedUtc

    $state = Get-LauncherState
    $state.LastDiscordExePath = $actualDiscordExe
    Save-LauncherState -State $state

    Write-Host "`n[TAMAM] Equicord ve VPN rotasi hazir." -ForegroundColor Green
    if ($syncWarning) {
        Show-LauncherWarningDialog -Message $syncWarning
    }
}
catch {
    $exitCode = 1
    $failureMessage = $_.Exception.Message
    if ($discordManaged) {
        Stop-Discord
    }
    Write-Host "`n[KRITIK HATA] $($_.Exception.Message)" -ForegroundColor Red
    if ($discordManaged) {
        Write-Host "Discord guvenli olmayan veya eksik bir durumla otomatik baslatilmadi." -ForegroundColor Yellow
    }
    else {
        Write-Host "On kontrol basarisiz; Discord'a dokunulmadi." -ForegroundColor Yellow

    }
}
finally {
    if ($mutexAcquired -and $null -ne $mutex) {
        try { $mutex.ReleaseMutex() } catch { }
    }
    if ($null -ne $mutex) {
        $mutex.Dispose()
    }
    if ($transcriptStarted) {
        try { Stop-Transcript | Out-Null } catch { }
    }
    Limit-LauncherLogs -Maximum 5
    if ($exitCode -ne 0 -and $failureMessage -and -not $CheckOnly -and -not $env:DISCORD_LAUNCHER_NO_DIALOG -and -not $env:CI) {
        Show-LauncherFailureDialog -Title 'Equicord Launcher - Hata' -Message $failureMessage -LogPath $logPath
    }
}

exit $exitCode
