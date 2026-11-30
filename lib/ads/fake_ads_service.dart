import 'ads_service.dart';

/// Widget testlerinde anında başarılı kabul edilen reklam.
class FakeAdsService implements AdsService {
  var interstitialCalls = 0;
  var rewardedCalls = 0;
  var interstitialResult = true;
  var rewardedResult = true;

  @override
  Future<void> warmUp() async {}

  @override
  Future<bool> showInterstitial() async {
    interstitialCalls++;
    return interstitialResult;
  }

  @override
  Future<bool> showRewarded() async {
    rewardedCalls++;
    return rewardedResult;
  }

  @override
  Future<bool> showRewardedContinue() => showRewarded();

  @override
  Future<bool> showRewardedTimes(int count) async {
    if (count <= 0) return true;
    for (var i = 0; i < count; i++) {
      if (!await showRewarded()) return false;
    }
    return true;
  }
}
