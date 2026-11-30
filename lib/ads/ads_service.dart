/// Kampanya reklamları. Testlerde [FakeAdsService] kullanılır.
abstract class AdsService {
  Future<void> warmUp();

  /// Her iki bölümde bir geçiş reklamı. Hazır değilse `false`.
  Future<bool> showInterstitial();

  /// Ödüllü reklam. Kullanıcı ödülü kazanırsa `true`.
  Future<bool> showRewarded();

  /// Mayına basınca devam. Ödül tamamlanınca `true`.
  Future<bool> showRewardedContinue() => showRewarded();

  /// Ardışık [count] ödüllü reklam. Hepsi tamamlanırsa `true`.
  Future<bool> showRewardedTimes(int count) async {
    if (count <= 0) return true;
    for (var i = 0; i < count; i++) {
      if (!await showRewarded()) return false;
    }
    return true;
  }
}
