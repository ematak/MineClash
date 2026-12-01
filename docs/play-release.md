# MineClash — Play Store (dahili test → üretim)

## İmza (yedek)

- Keystore: `android/upload-keystore.jks`
- Şifreler: `android/key.properties`
- Yerel kopya: `android/signing-backup/`
- Bunlar **git’e girmez**. USB / şifreli bulut yedeği alın; kaybolursa aynı paket adıyla güncelleme imzalanamaz.

AAB üretimi:

```bash
flutter build appbundle --release
```

Çıktı: `build/app/outputs/bundle/release/app-release.aab`

## Gizlilik politikası URL

Kaynak: [`privacy.html`](privacy.html)

Play Console’a yapıştırın (çalışan URL):

- `https://ematak.github.io/MineClash/privacy.html` (GitHub Pages `/docs`)
- Yedek: `https://cdn.jsdelivr.net/gh/ematak/MineClash@main/docs/privacy.html`

## AAB dosyası

- `build/app/outputs/bundle/release/app-release.aab`
- Masaüstü kopyası: `MineClash-0.1.2.aab`
- Sürüm: `0.1.2` (versionCode `3`)
- Paket: `com.mineclash.mineclash`

## Dahili test checklist

1. [Play Console](https://play.google.com/console) → Create app → MineClash (Game, Free)
2. Package: `com.mineclash.mineclash`
3. Declarations: ads = yes
4. Content rating questionnaire
5. Data safety (Advertising ID / device IDs via AdMob; local progress not collected by us)
6. Store listing: title, short/full description, icon, ≥2 phone screenshots
7. Privacy policy URL
8. Testing → Internal testing → Create release → upload AAB → add testers → Start rollout
9. Telefonda eski sideload APK’yı silin; Play test linkiyle kurun

## Üretim (dahili test OK sonrası)

1. Play Console → **Production** → Create release (veya internal release’i promote et)
2. Aynı veya yeni AAB; countries seç; Review → Start rollout to Production
3. İnceleme (genelde birkaç saat–birkaç gün)
4. **AdMob** → Uygulamalar → MineClash → **Mağaza ekle** → Google Play
5. App readiness “Ready” olana kadar reklam doluluğu sınırlı kalabilir
6. Keystore yedeğini saklamaya devam edin (`android/signing-backup/`)
