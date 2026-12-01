# Dahili test — sizin yapmanız gerekenler

Otomasyon Play Console’da **Google şifre ekranında** durdu. Giriş sizde.

## Hazır dosyalar

| Ne | Nerede |
|----|--------|
| AAB | `Desktop\MineClash-0.1.2.aab` veya `build\app\outputs\bundle\release\app-release.aab` |
| Gizlilik URL | `https://cdn.jsdelivr.net/gh/ematak/MineClash@main/docs/privacy.html` |
| Metinler | `docs/store/listing-tr.txt` |
| İkon | `docs/store/icon-512.png` |
| Feature graphic | `docs/store/feature-graphic.png` |
| Ekran görüntüleri | `docs/store/phone-1-home.png`, `phone-2.png` |

Paket: `com.mineclash.mineclash` · Sürüm `0.1.2` (3)

## Adımlar

1. Chrome’da [Play Console](https://play.google.com/console) → **ematak34** hesabıyla giriş.
2. **Create app** → MineClash · Game · Free · deklarasyonları kabul.
3. Dashboard’daki checklist:
   - App access (tümü erişilebilir)
   - Ads → **Yes, my app contains ads**
   - Content rating → anketi doldur (Puzzle / mild)
   - Data safety → AdMob reklam kimliği / cihaz kimliği toplanır (üçüncü taraf); oyun ilerlemesi sadece cihazda
   - Store listing → metin + ikon + feature graphic + ≥2 telefon screenshot
   - Privacy policy → yukarıdaki URL
4. **Testing → Internal testing → Create new release**
5. AAB’yi yükle → Release notes: `Internal test 0.1.2`
6. Testers → e-posta listenizi ekleyin (kendi Gmail/Hotmail)
7. **Start rollout to Internal testing**
8. Telefonda eski sideload MineClash’i silin → test linkiyle Play’den kurun

## Sonra üretim

Dahili test OK olunca: Production’a promote + AdMob’da Play mağazasını bağla.  
Ayrıntı: [`../play-release.md`](../play-release.md)
