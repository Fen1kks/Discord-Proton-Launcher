# v1.2.3 - Start Discord through GoodbyeDPI when the VPN is down

## Türkçe

- Proton VPN bağlı değilse başlatıcı hemen GoodbyeDPI'ın (`goodbyedpi.exe`) çalışıp çalışmadığına bakar. Çalışıyorsa Discord VPN olmadan açılır. GoodbyeDPI hem `.cmd` dosyasıyla hem servis olarak çalıştırıldığında algılanır.
- İkisi de yoksa başlatıcı en fazla 60 saniye bekler (önceden 180). Bu sürede VPN bağlanırsa ya da GoodbyeDPI açılırsa Discord hemen başlar; aksi halde hata penceresi gösterilir.
- Roblox VPN eşitlemesi ve `-CheckOnly` eskisi gibi beklemeden çalışır.
- 1.2.2 kullanıcıları bu sürümü otomatik alır.

## English

- When Proton VPN is not connected, the launcher immediately checks whether GoodbyeDPI (`goodbyedpi.exe`) is running. If it is, Discord starts without the VPN. GoodbyeDPI is detected whether it runs from a `.cmd` file or as a service.
- If neither is available, the launcher waits up to 60 seconds (was 180). Discord starts as soon as the VPN connects or GoodbyeDPI starts; otherwise an error dialog is shown.
- Roblox VPN sync and `-CheckOnly` still run without waiting.
- 1.2.2 users receive this release automatically.
