import 'ads_service.dart';
import 'fake_ads_service.dart';

/// Uygulama geneli reklam girişi. Testlerde [install] ile sahte verilir.
abstract final class Ads {
  static AdsService _service = FakeAdsService();

  static AdsService get instance => _service;

  static void install(AdsService service) {
    _service = service;
  }

  /// Temizlenen bölüm çift numaradaysa geçiş reklamı gösterilir.
  static bool shouldOfferLevelInterstitial(int clearedLevel) {
    return clearedLevel > 0 && clearedLevel % 2 == 0;
  }
}
