import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ads_ids.dart';
import 'ads_service.dart';

/// Google AdMob — ödüllü geçiş birimi (Rewarded Interstitial).
class AdMobAdsService implements AdsService {
  RewardedInterstitialAd? _rewarded;
  var _warming = false;
  Future<void>? _rewardedLoad;

  String get _rewardedId =>
      Platform.isIOS ? AdsIds.iosRewarded : AdsIds.androidRewarded;

  @override
  Future<void> warmUp() async {
    if (_warming) return;
    _warming = true;
    try {
      // 13 yaş altı hedef kitle (Families Policy): çocuk yönelimli + G dereceli reklam.
      await MobileAds.instance.updateRequestConfiguration(
        RequestConfiguration(
          tagForChildDirectedTreatment:
              TagForChildDirectedTreatment.yes,
          tagForUnderAgeOfConsent: TagForUnderAgeOfConsent.yes,
          maxAdContentRating: MaxAdContentRating.g,
        ),
      );
      await MobileAds.instance.initialize();
      await _loadRewarded();
    } catch (error, stack) {
      debugPrint('AdMob warmUp failed: $error\n$stack');
    } finally {
      _warming = false;
    }
  }

  Future<void> _loadRewarded() {
    final pending = _rewardedLoad;
    if (pending != null) return pending;
    final ready = Completer<void>();
    _rewardedLoad = ready.future.whenComplete(() {
      _rewardedLoad = null;
    });
    RewardedInterstitialAd.load(
      adUnitId: _rewardedId,
      request: const AdRequest(),
      rewardedInterstitialAdLoadCallback: RewardedInterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _rewarded?.dispose();
          _rewarded = ad;
          if (!ready.isCompleted) ready.complete();
        },
        onAdFailedToLoad: (error) {
          debugPrint('Rewarded interstitial load failed: $error');
          _rewarded = null;
          if (!ready.isCompleted) ready.complete();
        },
      ),
    );
    return _rewardedLoad!;
  }

  Future<bool> _showLoaded({required bool requireReward}) async {
    if (_rewarded == null) {
      await _loadRewarded().timeout(
        const Duration(seconds: 8),
        onTimeout: () {},
      );
    }
    final ad = _rewarded;
    if (ad == null) {
      debugPrint('Rewarded interstitial unavailable');
      return false;
    }
    _rewarded = null;
    final done = Completer<bool>();
    var earned = false;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (shown) {
        shown.dispose();
        if (!done.isCompleted) {
          done.complete(requireReward ? earned : true);
        }
        unawaited(_loadRewarded());
      },
      onAdFailedToShowFullScreenContent: (shown, error) {
        debugPrint('Rewarded interstitial show failed: $error');
        shown.dispose();
        if (!done.isCompleted) done.complete(false);
        unawaited(_loadRewarded());
      },
    );
    try {
      await ad.show(
        onUserEarnedReward: (ad, reward) {
          earned = true;
        },
      );
    } catch (error) {
      debugPrint('Rewarded interstitial show threw: $error');
      ad.dispose();
      unawaited(_loadRewarded());
      return false;
    }
    return done.future;
  }

  @override
  Future<bool> showInterstitial() => _showLoaded(requireReward: false);

  @override
  Future<bool> showRewarded() => _showLoaded(requireReward: true);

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
