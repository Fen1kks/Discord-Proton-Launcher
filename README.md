# Discord Proton Launcher

[![Release downloads](https://img.shields.io/github/downloads/Fen1kks/Discord-Proton-Launcher/total?label=downloads)](https://github.com/Fen1kks/Discord-Proton-Launcher/releases)

[Türkçe](./README.tr.md)

Whenever Discord updates, its entry in Proton VPN's app list goes out of date and
Discord stops using the VPN. This launcher keeps that entry current: open Discord
with it instead of the usual shortcut, and it takes care of the rest. It can do the
same for Roblox.

- [Which package do I need?](#which-package-do-i-need)
- [Setup](#setup)
- [Everyday use](#everyday-use)
- [Roblox](#roblox)
- [Updates](#updates)
- [Developer-Equicord](#developer-equicord)
- [Troubleshooting](#troubleshooting)
- [Privacy](#privacy)

## Which package do I need?

| Your situation | Package |
| --- | --- |
| I use regular Discord | [Standard](https://github.com/Fen1kks/Discord-Proton-Launcher/releases/latest/download/Discord-Proton-Launcher-Standard.zip) |
| I use Equicord but do not change its source code | [Standard](https://github.com/Fen1kks/Discord-Proton-Launcher/releases/latest/download/Discord-Proton-Launcher-Standard.zip) |
| I only want this for Roblox | [Standard](https://github.com/Fen1kks/Discord-Proton-Launcher/releases/latest/download/Discord-Proton-Launcher-Standard.zip) |
| I build my own Equicord fork from source | [Developer-Equicord](https://github.com/Fen1kks/Discord-Proton-Launcher/releases/latest/download/Discord-Proton-Launcher-Developer-Equicord.zip) |

If you are unsure, download **Standard**.

## Setup

You need Windows 10 or 11, the Discord desktop app, and Proton VPN with your account
signed in. Discord is not needed if you only use the Roblox tool.

### 1. Set up Proton VPN

You only need to do this once:

1. In Proton VPN, open **Settings > Split Tunneling** and turn it on.
2. Choose **Only included apps go through VPN**.
3. Add Discord to the app list. The file is here:

   ```text
   %LocalAppData%\Discord\app-*\Discord.exe
   ```

   The `app-*` folder name contains Discord's version number. Do not add the
   `Update.exe` file from the folder above it.

### 2. Set up the launcher

1. Extract the ZIP to a permanent folder. Keep all the files together.
2. Connect to Proton VPN.
3. Double-click `DiscordLauncher.bat`. If Discord is open, it closes and reopens.
4. When the window shows `[TAMAM]` ("done"), setup is complete.

Do not run the files as administrator. Windows may show a warning the first time.
The launcher's own messages are in Turkish.

## Everyday use

| File | When to use it |
| --- | --- |
| `DiscordBaslat.vbs` | To open Discord every day. Shows no window. |
| `DiscordLauncher.bat` | For first-time setup or when something goes wrong. Shows progress and errors. |
| `RobloxVpnSync.bat` | After Roblox updates, before you join a game. |
| `GuncellemeleriDenetle.bat` | To install a new launcher version without waiting. |

The Developer-Equicord package has `EquicordLauncher.bat` instead of `DiscordLauncher.bat`.

Proton VPN must be connected when you open Discord. If it is not, the launcher waits for
about a minute and then stops without opening Discord. If you use GoodbyeDPI and it is
running, Discord opens without the VPN.

Proton VPN may restart after a Discord update. If a window titled
**Proton VPN - Yeniden baglanin** appears, disconnect and reconnect in Proton VPN
first, then press **OK**.

### Desktop and taskbar shortcut

1. Right-click the desktop and choose **New > Shortcut**.
2. Enter this location, using your own folder path:

   ```text
   C:\Windows\System32\wscript.exe "C:\PACKAGE-FOLDER\DiscordBaslat.vbs"
   ```

3. Name the shortcut `Discord`.
4. For the Discord icon, open **Properties > Change Icon** and select
   `%LocalAppData%\Discord\Update.exe`.
5. Right-click the shortcut, pin it to the taskbar, and unpin the old Discord icon.

If you move the package folder, update the path in the shortcut too.

## Roblox

Skip this section if you do not use Roblox.

After Roblox finishes updating and before you join a game, double-click
`RobloxVpnSync.bat`. It adds Roblox to the Proton VPN list or refreshes its entry, but
does not open the game. Split tunneling must be set up as described above.

Once Roblox is on the list, its entry is also refreshed each time you open Discord with
this launcher. If it is not on the list, the Discord launcher will not add it.

## Updates

**Automatic:** When you open the launcher, it looks for a new version at most once a day
and installs it if there is one. Nothing runs in the background.

**To update right away:** Double-click `GuncellemeleriDenetle.bat`. It installs a new
version immediately if one is available and shows the result. It does not open Discord
or Roblox.

Your settings and shortcuts are kept. If an update fails, you stay on your current
version. Do not delete the `.updates` folder or the original files in the package folder.

If your version is older than 1.1.0, download the new package manually once. Use the
package links above, not GitHub's **Code > Download ZIP**. Details:
[UPDATING.md](./UPDATING.md).

## Developer-Equicord

This package is only for people who build their own Equicord fork from source. You also
need Git, Node.js 22 or newer, pnpm, and a local copy of your fork with a remote that
points to the main Equicord repository.

1. Set up Proton VPN [as described above](#1-set-up-proton-vpn).
2. Run `EquicordLauncher.bat`.
3. When asked, enter your fork's folder, the remote name and the branch name. The
   defaults for the last two are `upstream` and `main`.

Each time you open it, the launcher brings new Equicord changes into your fork, builds if
needed, repairs Equicord's connection to Discord and opens Discord. It never pushes
anything to GitHub.

- **If there is a conflict:** The merge is undone, Discord opens with your previous code
  and you see a warning. Resolve the conflict in your own repository.
- **To change the repository, remote or branch:** Delete `launcher-config.json` and run the
  launcher again.

## Troubleshooting

| Problem | What to do |
| --- | --- |
| Discord does not open with `DiscordBaslat.vbs` | Run your package's `DiscordLauncher.bat` or `EquicordLauncher.bat` and read the message. |
| Split Tunneling is off or in the wrong mode | Check your [Proton VPN settings](#1-set-up-proton-vpn). |
| Discord did not open because Proton VPN was not connected | Connect Proton VPN or start GoodbyeDPI, then run the launcher again. |
| Discord cannot reach its update server | Disconnect and reconnect Proton VPN, then run the launcher again. |
| The launcher is already running (`zaten calisiyor`) | Wait for the earlier launch to finish, then try again. |
| Roblox is not using the VPN | Close Roblox, run `RobloxVpnSync.bat`, then open the game again. |

To check your setup without changing anything, open a terminal in the package folder and
run the matching command:

```powershell
.\DiscordLauncher.bat -CheckOnly
```

```powershell
.\EquicordLauncher.bat -CheckOnly
```

```powershell
.\RobloxVpnSync.bat -WhatIf
```

The last 5 Discord launcher logs are in the package's `logs` folder. If the problem
continues, [report it on GitHub](https://github.com/Fen1kks/Discord-Proton-Launcher/issues).

## Privacy

The launcher runs on your computer and does not send your account information anywhere. It
makes a dated backup before changing Proton VPN's settings.

When asking for help, do not share `UserSettings*.json` files, the
`DiscordVpnSyncBackups` folder or `launcher-config.json`. If you share a log, hide the
username and folder paths in it first.

---

This is an unofficial project and is not affiliated with Proton AG, Discord, Roblox
Corporation or Equicord. A future Proton VPN update may require a launcher update. The
download counter includes automatic updates and repeat downloads. License:
[MIT](./LICENSE).
