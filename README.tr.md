# Discord Proton Launcher

[![Sürüm indirmeleri](https://img.shields.io/github/downloads/Fen1kks/Discord-Proton-Launcher/total?label=indirme)](https://github.com/Fen1kks/Discord-Proton-Launcher/releases)

[English](./README.md)

Discord her güncellendiğinde Proton VPN'in uygulama listesindeki Discord kaydı
eskir ve Discord VPN'den geçmemeye başlar. Bu başlatıcı kaydı sizin yerinize
günceller: Discord'u normal kısayolu yerine bununla açarsınız, gerisini o halleder.
İsterseniz aynı işi Roblox için de yapar.

- [Hangi paketi indirmeliyim?](#hangi-paketi-indirmeliyim)
- [Kurulum](#kurulum)
- [Günlük kullanım](#günlük-kullanım)
- [Roblox](#roblox)
- [Güncellemeler](#güncellemeler)
- [Developer-Equicord](#developer-equicord)
- [Sorun giderme](#sorun-giderme)
- [Gizlilik](#gizlilik)

## Hangi paketi indirmeliyim?

| Durumunuz | Paket |
| --- | --- |
| Normal Discord kullanıyorum | [Standard](https://github.com/Fen1kks/Discord-Proton-Launcher/releases/latest/download/Discord-Proton-Launcher-Standard.zip) |
| Equicord kullanıyorum ama kaynak kodunu değiştirmiyorum | [Standard](https://github.com/Fen1kks/Discord-Proton-Launcher/releases/latest/download/Discord-Proton-Launcher-Standard.zip) |
| Yalnızca Roblox için kullanacağım | [Standard](https://github.com/Fen1kks/Discord-Proton-Launcher/releases/latest/download/Discord-Proton-Launcher-Standard.zip) |
| Kendi Equicord fork'umu kaynaktan derliyorum | [Developer-Equicord](https://github.com/Fen1kks/Discord-Proton-Launcher/releases/latest/download/Discord-Proton-Launcher-Developer-Equicord.zip) |

Emin değilseniz **Standard** paketini indirin.

## Kurulum

Windows 10 veya 11, masaüstü Discord uygulaması ve oturum açılmış Proton VPN gerekir.
Yalnızca Roblox için kullanacaksanız Discord gerekmez.

### 1. Proton VPN'i ayarlayın

Bunu bir kez yapmanız yeterli:

1. Proton VPN'de **Settings > Split Tunneling** bölümünü açıp özelliği etkinleştirin.
2. **Only included apps go through VPN** (yalnızca eklenen uygulamalar VPN'den
   geçsin) modunu seçin.
3. Uygulama listesine Discord'u ekleyin. Dosya şu klasördedir:

   ```text
   %LocalAppData%\Discord\app-*\Discord.exe
   ```

   `app-*` klasörünün adında Discord'un sürüm numarası yazar. Bir üst klasördeki
   `Update.exe` dosyasını eklemeyin.

### 2. Başlatıcıyı kurun

1. İndirdiğiniz ZIP'i kalıcı bir klasöre çıkarın. Dosyaları birbirinden ayırmayın.
2. Proton VPN'e bağlanın.
3. `DiscordLauncher.bat` dosyasına çift tıklayın. Discord açıksa kapanıp yeniden açılır.
4. Pencerede `[TAMAM]` yazısını gördüyseniz kurulum bitmiştir.

Dosyaları yönetici olarak çalıştırmayın. Windows ilk açılışta uyarı gösterebilir.

## Günlük kullanım

| Dosya | Ne zaman kullanılır? |
| --- | --- |
| `DiscordBaslat.vbs` | Discord'u her gün açmak için. Pencere göstermez. |
| `DiscordLauncher.bat` | İlk kurulumda veya sorun olduğunda. İlerlemeyi ve hataları gösterir. |
| `RobloxVpnSync.bat` | Roblox güncellendikten sonra, oyuna girmeden önce. |
| `GuncellemeleriDenetle.bat` | Başlatıcının yeni sürümünü beklemeden kurmak için. |

Developer-Equicord paketinde `DiscordLauncher.bat` yerine `EquicordLauncher.bat` bulunur.

Discord'u açarken Proton VPN bağlı olmalıdır. Bağlı değilse başlatıcı bir dakika kadar
bekler, yine bağlantı yoksa Discord'u açmaz. GoodbyeDPI kullanıyorsanız ve açıksa
Discord VPN olmadan da açılır.

Discord güncellendiyse Proton VPN yeniden başlatılabilir. Bağlantıyı kesip yeniden
bağlanmanızı isteyen bir pencere çıkarsa önce Proton VPN'de bunu yapın, sonra
**Tamam**'a basın.

### Masaüstü ve görev çubuğu kısayolu

1. Masaüstüne sağ tıklayıp **Yeni > Kısayol** seçin.
2. Konum olarak, kendi klasör yolunuzla şunu yazın:

   ```text
   C:\Windows\System32\wscript.exe "C:\PAKET-KLASÖRÜ\DiscordBaslat.vbs"
   ```

3. Kısayola `Discord` adını verin.
4. Discord simgesi için **Özellikler > Simge Değiştir** bölümünde
   `%LocalAppData%\Discord\Update.exe` dosyasını seçin.
5. Kısayola sağ tıklayıp görev çubuğuna sabitleyin ve eski Discord simgesini kaldırın.

Paket klasörünü taşırsanız kısayoldaki yolu da değiştirin.

## Roblox

Roblox kullanmıyorsanız bu bölümü atlayabilirsiniz.

Roblox güncellemesi bittikten sonra, oyuna girmeden önce `RobloxVpnSync.bat`
dosyasına çift tıklayın. Roblox'u Proton VPN listesine ekler veya kaydını günceller,
ama oyunu açmaz. Proton VPN'deki split tunneling ayarı yukarıdaki gibi olmalıdır.

Roblox bir kez listeye eklendikten sonra Discord'u bu başlatıcıyla her açtığınızda
onun kaydı da yenilenir. Listede yoksa Discord başlatıcısı kendiliğinden eklemez.

## Güncellemeler

**Otomatik:** Başlatıcı, siz onu açtığınızda günde en fazla bir kez yeni sürüm arar
ve bulursa kurar. Arka planda çalışmaz.

**Hemen güncellemek için:** `GuncellemeleriDenetle.bat` dosyasına çift tıklayın.
Yeni sürüm varsa hemen kurar ve sonucu gösterir. Discord'u veya Roblox'u açmaz.

Ayarlarınız ve kısayollarınız korunur. Güncelleme başarısız olursa mevcut sürümle
devam edersiniz. Paket klasöründeki `.updates` klasörünü ve ilk kurulum dosyalarını
silmeyin.

1.1.0'dan eski bir sürüm kullanıyorsanız yeni paketi bir kez elle indirin.
GitHub'daki **Code > Download ZIP** ile indirilen dosyalar yerine yukarıdaki paket
bağlantılarını kullanın. Ayrıntılar: [UPDATING.md](./UPDATING.md).

## Developer-Equicord

Bu paket yalnızca kendi Equicord fork'unu kaynaktan derleyenler içindir. Ek olarak
Git, Node.js 22 veya üzeri, pnpm ve ana Equicord deposunu gösteren bir remote'u
olan yerel fork'unuz gerekir.

1. Proton VPN'i [yukarıdaki gibi](#1-proton-vpni-ayarlayın) ayarlayın.
2. `EquicordLauncher.bat` dosyasını çalıştırın.
3. Sorulduğunda fork'unuzun klasörünü, remote adını ve branch adını girin.
   Son ikisi için varsayılanlar `upstream` ve `main`'dir.

Her açılışta Equicord'daki yenilikler fork'unuza alınır, gerekiyorsa derleme yapılır,
Equicord'un Discord'a bağlantısı onarılır ve Discord açılır. Değişiklikler GitHub'a
gönderilmez.

- **Çakışma çıkarsa:** Birleştirme geri alınır, Discord önceki kodla açılır ve uyarı
  gösterilir. Çakışmayı kendi deponuzda çözün.
- **Depo, remote veya branch değiştirmek için:** `launcher-config.json` dosyasını silip
  başlatıcıyı yeniden çalıştırın.

## Sorun giderme

| Sorun | Çözüm |
| --- | --- |
| `DiscordBaslat.vbs` ile Discord açılmıyor | Paketinizdeki `DiscordLauncher.bat` veya `EquicordLauncher.bat` dosyasını çalıştırıp mesajı okuyun. |
| Split Tunneling etkin değil veya modu yanlış | [Proton VPN ayarlarını](#1-proton-vpni-ayarlayın) kontrol edin. |
| Proton VPN bağlanmadığı için Discord açılmadı | Proton VPN'e bağlanın veya GoodbyeDPI'ı açın, sonra başlatıcıyı tekrar çalıştırın. |
| Discord güncelleme sunucusuna ulaşamıyor | Proton VPN bağlantısını kesip yeniden bağlanın, başlatıcıyı tekrar çalıştırın. |
| Başlatıcı zaten çalışıyor | Önceki açılışın bitmesini bekleyip tekrar deneyin. |
| Roblox VPN'den geçmiyor | Roblox'u kapatın, `RobloxVpnSync.bat` dosyasını çalıştırın ve oyunu yeniden açın. |

Hiçbir şeyi değiştirmeden kontrol yapmak için paket klasöründe bir terminal açın ve
ilgili komutu çalıştırın:

```powershell
.\DiscordLauncher.bat -CheckOnly
```

```powershell
.\EquicordLauncher.bat -CheckOnly
```

```powershell
.\RobloxVpnSync.bat -WhatIf
```

Discord başlatıcılarının son 5 kaydı paket klasöründeki `logs` klasöründedir. Sorun
çözülmezse [GitHub'da bildirin](https://github.com/Fen1kks/Discord-Proton-Launcher/issues).

## Gizlilik

Başlatıcı bilgisayarınızda çalışır ve hesap bilgilerinizi hiçbir yere göndermez.
Proton VPN ayarlarını değiştirmeden önce tarihli bir yedek alır.

Yardım isterken `UserSettings*.json` dosyalarını, `DiscordVpnSyncBackups` klasörünü
veya `launcher-config.json` dosyasını paylaşmayın. Log paylaşacaksanız içindeki
kullanıcı adını ve klasör yollarını gizleyin.

---

Bu proje resmî değildir; Proton AG, Discord, Roblox Corporation veya Equicord ile
bağlantısı yoktur. Gelecekteki bir Proton VPN güncellemesi, başlatıcının da
güncellenmesini gerektirebilir. İndirme sayacı otomatik güncellemeleri ve tekrar
indirmeleri de sayar. Lisans: [MIT](./LICENSE).
