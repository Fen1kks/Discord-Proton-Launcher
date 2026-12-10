# v1.2.4 - Install the pnpm version Equicord needs before building

## Türkçe

- Developer-Equicord başlatıcısı artık derlemeden önce Equicord'un `package.json` dosyasındaki `packageManager` satırını okur. Kurulu pnpm sürümü farklıysa önce `npm install -g pnpm@<sürüm>` ile doğru sürümü kurar.
- Equicord yeni bir pnpm sürümüne geçtiğinde görülen `ERR_PNPM_INVALID_SELECTOR` gibi kurulum hataları artık oluşmaz.
- Standard sürümde değişiklik yoktur.
- 1.2.3 kullanıcıları bu sürümü otomatik alır.

## English

- The Developer-Equicord launcher now reads `packageManager` from Equicord's `package.json` before building. When the installed pnpm version differs, it first installs the right one with `npm install -g pnpm@<version>`.
- Install errors such as `ERR_PNPM_INVALID_SELECTOR`, seen when Equicord moves to a newer pnpm, no longer happen.
- The Standard edition is unchanged.
- 1.2.3 users receive this release automatically.
