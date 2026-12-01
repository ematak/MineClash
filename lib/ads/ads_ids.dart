/// AdMob kimlikleri.
///
/// App ID (`~`) AndroidManifest / Info.plist'te de aynı olmalı.
/// Debug/profile'da Google örnek birimleri kullanılır; release'te gerçek birimler.
abstract final class AdsIds {
  /// MineClash (Android) — AdMob uygulama kimliği.
  static const androidAppId = 'ca-app-pub-6425907894199062~6624370556';

  /// MineClash (iOS) — AdMob uygulama kimliği.
  static const iosAppId = 'ca-app-pub-6425907894199062~3579404814';

  /// MineClash_Interstitial (Android) — her 2 bölümde bir geçiş.
  static const androidInterstitial =
      'ca-app-pub-6425907894199062/3483201895';

  /// MineClash_Rewarded (Android) — devam et / mağaza.
  static const androidRewarded = 'ca-app-pub-6425907894199062/7042126772';

  /// MineClash_Interstitial (iOS).
  static const iosInterstitial = 'ca-app-pub-6425907894199062/1148682595';

  /// MineClash_Rewarded (iOS).
  static const iosRewarded = 'ca-app-pub-6425907894199062/6053972022';

  /// Google örnek geçiş (Android).
  static const androidInterstitialTest =
      'ca-app-pub-3940256099942544/1033173712';

  /// Google örnek ödüllü (Android).
  static const androidRewardedTest =
      'ca-app-pub-3940256099942544/5224354917';

  /// Google örnek geçiş (iOS).
  static const iosInterstitialTest =
      'ca-app-pub-3940256099942544/4411468910';

  /// Google örnek ödüllü (iOS).
  static const iosRewardedTest =
      'ca-app-pub-3940256099942544/1712485313';

  static String androidInterstitialFor({required bool release}) =>
      release ? androidInterstitial : androidInterstitialTest;

  static String androidRewardedFor({required bool release}) =>
      release ? androidRewarded : androidRewardedTest;

  static String iosInterstitialFor({required bool release}) =>
      release ? iosInterstitial : iosInterstitialTest;

  static String iosRewardedFor({required bool release}) =>
      release ? iosRewarded : iosRewardedTest;
}
