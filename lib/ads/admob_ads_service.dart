import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ads_ids.dart';
import 'ads_service.dart';

/// Google AdMob — geçiş + ödüllü reklam birimleri.
///
/// Ödül yalnızca [RewardedAd.show] içindeki `onUserEarnedReward` sonrası
/// `true` döner. Yükleme/gösterim başarısızsa `false` döner; çağıran taraf
/// oyunu kesmeden devam eder.
class AdMobAdsService implements AdsService {
  InterstitialAd? _interstitial;
  RewardedAd? _rewarded;
  var _warming = false;
  Future<void>? _interstitialLoad;
  Future<void>? _rewardedLoad;

  String get _interstitialId {
    if (Platform.isIOS) {
      return AdsIds.iosInterstitialFor(release: kReleaseMode);
    }
    return AdsIds.androidInterstitialFor(release: kReleaseMode);
  }

  String get _rewardedId {
    if (Platform.isIOS) {
      return AdsIds.iosRewardedFor(release: kReleaseMode);
    }
    return AdsIds.androidRewardedFor(release: kReleaseMode);
  }

  @override
  Future<void> warmUp() async {
    if (_warming) return;
    _warming = true;
    try {
      // Families / çocuk hedef kitle: yaş kısıtlı + G dereceli içerik.
      await MobileAds.instance.updateRequestConfiguration(
        RequestConfiguration(
          ageRestrictedTreatment: AgeRestrictedTreatment.child,
          maxAdContentRating: MaxAdContentRating.g,
        ),
      );
      await MobileAds.instance.initialize();
      await Future.wait([_loadInterstitial(), _loadRewarded()]);
    } catch (error, stack) {
      debugPrint('AdMob warmUp failed: $error\n$stack');
    } finally {
      _warming = false;
    }
  }

  Future<void> _loadInterstitial() {
    final pending = _interstitialLoad;
    if (pending != null) return pending;
    final ready = Completer<void>();
    _interstitialLoad = ready.future.whenComplete(() {
      _interstitialLoad = null;
    });
    InterstitialAd.load(
      adUnitId: _interstitialId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitial?.dispose();
          _interstitial = ad;
          if (!ready.isCompleted) ready.complete();
        },
        onAdFailedToLoad: (error) {
          debugPrint('Interstitial load failed: $error');
          _interstitial = null;
          if (!ready.isCompleted) ready.complete();
        },
      ),
    );
    return _interstitialLoad!;
  }

  Future<void> _loadRewarded() {
    final pending = _rewardedLoad;
    if (pending != null) return pending;
    final ready = Completer<void>();
    _rewardedLoad = ready.future.whenComplete(() {
      _rewardedLoad = null;
    });
    RewardedAd.load(
      adUnitId: _rewardedId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rewarded?.dispose();
          _rewarded = ad;
          if (!ready.isCompleted) ready.complete();
        },
        onAdFailedToLoad: (error) {
          debugPrint('Rewarded load failed: $error');
          _rewarded = null;
          if (!ready.isCompleted) ready.complete();
        },
      ),
    );
    return _rewardedLoad!;
  }

  @override
  Future<bool> showInterstitial() async {
    try {
      if (_interstitial == null) {
        await _loadInterstitial().timeout(
          const Duration(seconds: 8),
          onTimeout: () {},
        );
      }
      final ad = _interstitial;
      if (ad == null) {
        debugPrint('Interstitial unavailable');
        return false;
      }
      _interstitial = null;
      final done = Completer<bool>();
      ad.fullScreenContentCallback = FullScreenContentCallback(
        onAdDismissedFullScreenContent: (shown) {
          shown.dispose();
          if (!done.isCompleted) done.complete(true);
          unawaited(_loadInterstitial());
        },
        onAdFailedToShowFullScreenContent: (shown, error) {
          debugPrint('Interstitial show failed: $error');
          shown.dispose();
          if (!done.isCompleted) done.complete(false);
          unawaited(_loadInterstitial());
        },
      );
      await ad.show();
      return await done.future;
    } catch (error, stack) {
      debugPrint('Interstitial show threw: $error\n$stack');
      unawaited(_loadInterstitial());
      return false;
    }
  }

  Future<bool> _showRewarded() async {
    try {
      if (_rewarded == null) {
        await _loadRewarded().timeout(
          const Duration(seconds: 8),
          onTimeout: () {},
        );
      }
      final ad = _rewarded;
      if (ad == null) {
        debugPrint('Rewarded unavailable');
        return false;
      }
      _rewarded = null;
      final done = Completer<bool>();
      var earned = false;
      ad.fullScreenContentCallback = FullScreenContentCallback(
        onAdDismissedFullScreenContent: (shown) {
          shown.dispose();
          // Ödül yalnızca onUserEarnedReward ile işaretlenmişse true.
          if (!done.isCompleted) done.complete(earned);
          unawaited(_loadRewarded());
        },
        onAdFailedToShowFullScreenContent: (shown, error) {
          debugPrint('Rewarded show failed: $error');
          shown.dispose();
          if (!done.isCompleted) done.complete(false);
          unawaited(_loadRewarded());
        },
      );
      ad.setImmersiveMode(true);
      await ad.show(
        onUserEarnedReward: (ad, reward) {
          earned = true;
        },
      );
      return await done.future;
    } catch (error, stack) {
      debugPrint('Rewarded show threw: $error\n$stack');
      unawaited(_loadRewarded());
      return false;
    }
  }

  @override
  Future<bool> showRewarded() => _showRewarded();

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
