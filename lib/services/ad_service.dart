import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Centralized Google AdMob Service for Habit Pet.
/// Supports opt-in Rewarded Video Ads only (no banners or interstitials).
class AdService {
  AdService._();

  static bool _isInitialized = false;
  static bool get isInitialized => _isInitialized;

  // Google AdMob Unit IDs (Production)
  static const String androidRewardedUnitId =
      'ca-app-pub-3803025185556307/3399883981';
  static const String iosRewardedUnitId =
      'ca-app-pub-3940256099942544/1712485313';

  // Google AdMob official sample/test unit IDs (used automatically in debug mode to prevent policy violations)
  static const String testAndroidRewardedUnitId =
      'ca-app-pub-3940256099942544/5224354917';

  static bool get isSupportedPlatform {
    if (kIsWeb) return false;
    try {
      return Platform.isAndroid || Platform.isIOS;
    } catch (_) {
      return false;
    }
  }

  static String get rewardedAdUnitId {
    if (kIsWeb) return '';
    if (kDebugMode) {
      return Platform.isAndroid ? testAndroidRewardedUnitId : iosRewardedUnitId;
    }
    return Platform.isAndroid ? androidRewardedUnitId : iosRewardedUnitId;
  }

  /// Initializes the Google Mobile Ads SDK on mobile platforms.
  static Future<void> initialize() async {
    if (!isSupportedPlatform) {
      debugPrint('AdService: Mobile Ads not supported on this platform.');
      return;
    }

    try {
      await MobileAds.instance.initialize();
      _isInitialized = true;
      debugPrint('AdService: Google Mobile Ads initialized successfully.');
      _loadRewardedAd();
    } catch (e) {
      debugPrint('AdService: Initialization error: $e');
    }
  }

  // Rewarded Video Ad Management
  static RewardedAd? _rewardedAd;
  static bool _isRewardedLoading = false;

  static void _loadRewardedAd() {
    if (!isSupportedPlatform || _isRewardedLoading || _rewardedAd != null) {
      return;
    }
    _isRewardedLoading = true;

    RewardedAd.load(
      adUnitId: rewardedAdUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rewardedAd = ad;
          _isRewardedLoading = false;
        },
        onAdFailedToLoad: (error) {
          debugPrint('AdService: Rewarded ad failed to load: $error');
          _rewardedAd = null;
          _isRewardedLoading = false;
        },
      ),
    );
  }

  /// Shows a rewarded ad. Triggers [onRewardEarned] when user watches full video.
  static void showRewardedAd({
    required void Function(int amount, String rewardType) onRewardEarned,
    void Function()? onAdClosed,
    void Function(String message)? onAdFailed,
  }) {
    if (!isSupportedPlatform) {
      // Debug/simulator convenience only: never grant rewards for free
      // in release builds on unsupported platforms.
      if (kDebugMode) {
        onRewardEarned(50, 'bonus');
        onAdClosed?.call();
      } else {
        onAdFailed?.call('Reward ads are not available on this platform.');
      }
      return;
    }

    if (_rewardedAd == null) {
      _loadRewardedAd();
      onAdFailed?.call(
        'Reward ad is currently loading. Please try again in a few moments.',
      );
      return;
    }

    _rewardedAd!.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _rewardedAd = null;
        _loadRewardedAd();
        onAdClosed?.call();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        _rewardedAd = null;
        _loadRewardedAd();
        onAdFailed?.call('Ad failed to play: ${error.message}');
      },
    );

    _rewardedAd!.show(
      onUserEarnedReward: (ad, reward) {
        onRewardEarned(reward.amount.toInt(), reward.type);
      },
    );
  }
}
