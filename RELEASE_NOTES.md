# v1.2.5 - Fix pnpm errors when Equicord changes its pnpm version

## Türkçe

- Equicord yeni bir pnpm sürümüne geçtiğinde Developer-Equicord başlatıcısı `This project is configured to use ... of pnpm` uyarısıyla duruyordu. Artık doğru pnpm sürümünü kurup devam eder.
- Equicord'un `pnpm-lock.yaml` dosyası eski pnpm sürümünü gösterdiğinde oluşan `ERR_PNPM_FROZEN_LOCKFILE_WITH_OUTDATED_LOCKFILE` hatası düzeltildi. Equicord'un bağımlılıkları yine kilit dosyasına göre kurulur.
- Bir komut başarısız olursa hata mesajı artık komutun kendi hata metnini de gösterir.
- Standard sürümde değişiklik yoktur.
- 1.2.4 kullanıcıları bu sürümü otomatik alır.

## English

- When Equicord moved to a new pnpm version, the Developer-Equicord launcher stopped on the `This project is configured to use ... of pnpm` warning. It now installs the right pnpm version and continues.
- Fixed the `ERR_PNPM_FROZEN_LOCKFILE_WITH_OUTDATED_LOCKFILE` error, seen when Equicord's `pnpm-lock.yaml` still lists the older pnpm version. Equicord's dependencies are still installed from the lockfile.
- When a command fails, the error message now includes the command's own error text.
- The Standard edition is unchanged.
- 1.2.4 users receive this release automatically.
