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

GitHub Pages (önerilen):

1. Repo Settings → Pages → Source: Deploy from branch `main` / folder `/docs`
2. URL: `https://ematak.github.io/MineClash/privacy.html`

Play Console’a bu URL’yi yapıştırın.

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

## Üretim (test OK sonrası)

1. Production → promote / new release with AAB
2. AdMob → app → Add store → Play listing → start app readiness review
