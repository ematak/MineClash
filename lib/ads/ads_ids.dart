/// AdMob kimlikleri.
///
/// App ID (`~`) AndroidManifest / Info.plist'te de aynı olmalı.
abstract final class AdsIds {
  static const androidAppId = 'ca-app-pub-4958798185133694~1186003746';

  /// iOS uygulaması açılınca gerçek ID ile değiştir.
  static const iosAppId = 'ca-app-pub-3940256099942544~1458002511';

  /// android-rewarded-ads — Ödüllü geçiş (Rewarded Interstitial).
  /// Devam et, mağaza altını ve şimdilik bölüm geçişinde de bu kullanılır.
  static const androidRewarded = 'ca-app-pub-4958798185133694/4360008179';

  /// Aynı birim: henüz ayrı "Geçiş reklamı" yok.
  static const androidInterstitial = androidRewarded;

  static const iosInterstitial = 'ca-app-pub-3940256099942544/4411468910';
  static const iosRewarded = 'ca-app-pub-3940256099942544/1712485313';
}
