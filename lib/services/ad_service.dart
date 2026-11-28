import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:unity_ads_plugin/unity_ads_plugin.dart';
import 'remote_ad_config.dart';

abstract class AdService {
  Future<void> init();
  Future<bool> showRewardedAd(BuildContext context, {required String rewardDescription});
  Future<void> showInterstitialAd({BuildContext? context});
  void notifyActionClick({required BuildContext context});
  void notifyMergeOrBuy({required BuildContext context});
}

class UnityAdService implements AdService {
  static const String iosGameId = '6234326';
  static const String androidGameId = '6234327'; // Fallback Android game id
  static const String interstitialPlacementId = 'Interstitial_iOS';
  static const String rewardedPlacementId = 'Rewarded_iOS';

  bool _isInitialized = false;
  bool _isLoadingInterstitial = false;
  bool _isLoadingRewarded = false;
  bool _isInterstitialReady = false;
  bool _isRewardedReady = false;

  // Interstitial trigger counters
  int _mergeOrBuyCount = 0;
  int _actionButtonClickCount = 0;

  @override
  Future<void> init() async {
    if (kIsWeb) return;

    // Load remote/cached ad thresholds
    await RemoteAdConfig.loadConfig();

    // Request App Tracking Transparency permission on iOS before initializing ad SDK
    if (Platform.isIOS) {
      try {
        final status = await AppTrackingTransparency.trackingAuthorizationStatus;
        if (status == TrackingStatus.notDetermined) {
          // Small delay for UI readiness on app launch
          await Future.delayed(const Duration(milliseconds: 200));
          final requestedStatus = await AppTrackingTransparency.requestTrackingAuthorization();
          debugPrint('ATT Authorization status: $requestedStatus');
        } else {
          debugPrint('ATT Status already determined: $status');
        }
      } catch (e) {
        debugPrint('ATT request error: $e');
      }
    }

    final gameId = (Platform.isIOS) ? iosGameId : androidGameId;

    try {
      await UnityAds.init(
        gameId: gameId,
        testMode: false,
        onComplete: () {
          debugPrint('Unity Ads initialized successfully (gameId: $gameId)');
          _isInitialized = true;
          _loadInterstitial();
          _loadRewarded();
        },
        onFailed: (error, message) {
          debugPrint('Unity Ads failed to initialize: $error - $message');
        },
      );
    } catch (e) {
      debugPrint('Unity Ads init exception: $e');
    }
  }

  void _loadInterstitial() {
    if (_isLoadingInterstitial) return;
    _isLoadingInterstitial = true;

    UnityAds.load(
      placementId: interstitialPlacementId,
      onComplete: (placementId) {
        debugPrint('Unity Ads Interstitial loaded: $placementId');
        _isInterstitialReady = true;
        _isLoadingInterstitial = false;
      },
      onFailed: (placementId, error, message) {
        debugPrint('Unity Ads Interstitial load failed: $placementId - $error: $message');
        _isInterstitialReady = false;
        _isLoadingInterstitial = false;
      },
    );
  }

  void _loadRewarded() {
    if (_isLoadingRewarded) return;
    _isLoadingRewarded = true;

    UnityAds.load(
      placementId: rewardedPlacementId,
      onComplete: (placementId) {
        debugPrint('Unity Ads Rewarded loaded: $placementId');
        _isRewardedReady = true;
        _isLoadingRewarded = false;
      },
      onFailed: (placementId, error, message) {
        debugPrint('Unity Ads Rewarded load failed: $placementId - $error: $message');
        _isRewardedReady = false;
        _isLoadingRewarded = false;
      },
    );
  }

  @override
  void notifyMergeOrBuy({required BuildContext context}) {
    if (!RemoteAdConfig.adsEnabled) return;
    _mergeOrBuyCount++;
    // Interstitial is placed based on remotely configurable threshold (default: 2)
    if (_mergeOrBuyCount >= RemoteAdConfig.mergeOrBuyThreshold) {
      _mergeOrBuyCount = 0;
      showInterstitialAd(context: context);
    }
  }

  @override
  void notifyActionClick({required BuildContext context}) {
    if (!RemoteAdConfig.adsEnabled) return;
    _actionButtonClickCount++;
    // Interstitial is placed based on remotely configurable threshold (default: 4)
    if (_actionButtonClickCount >= RemoteAdConfig.actionButtonThreshold) {
      _actionButtonClickCount = 0;
      showInterstitialAd(context: context);
    }
  }

  @override
  Future<void> showInterstitialAd({BuildContext? context}) async {
    if (kIsWeb) return;

    if (!_isInitialized) {
      _loadInterstitial();
      return;
    }

    try {
      await UnityAds.showVideoAd(
        placementId: interstitialPlacementId,
        onStart: (placementId) => debugPrint('Interstitial started: $placementId'),
        onClick: (placementId) => debugPrint('Interstitial clicked: $placementId'),
        onSkipped: (placementId) {
          debugPrint('Interstitial skipped: $placementId');
          _isInterstitialReady = false;
          _loadInterstitial();
        },
        onComplete: (placementId) {
          debugPrint('Interstitial completed: $placementId');
          _isInterstitialReady = false;
          _loadInterstitial();
        },
        onFailed: (placementId, error, message) {
          debugPrint('Interstitial show failed: $placementId - $error: $message');
          _isInterstitialReady = false;
          _loadInterstitial();
        },
      );
    } catch (e) {
      debugPrint('Error showing interstitial: $e');
      _loadInterstitial();
    }
  }

  @override
  Future<bool> showRewardedAd(BuildContext context, {required String rewardDescription}) async {
    if (kIsWeb) return true;

    if (!_isInitialized) {
      await init();
    }

    final completer = Completer<bool>();

    try {
      await UnityAds.showVideoAd(
        placementId: rewardedPlacementId,
        onStart: (placementId) => debugPrint('Rewarded ad started: $placementId'),
        onClick: (placementId) => debugPrint('Rewarded ad clicked: $placementId'),
        onSkipped: (placementId) {
          debugPrint('Rewarded ad skipped: $placementId');
          _loadRewarded();
          if (!completer.isCompleted) completer.complete(false);
        },
        onComplete: (placementId) {
          debugPrint('Rewarded ad completed: $placementId');
          _loadRewarded();
          if (!completer.isCompleted) completer.complete(true);
        },
        onFailed: (placementId, error, message) async {
          debugPrint('Rewarded ad failed ($placementId: $error - $message), showing fallback reward dialog');
          _loadRewarded();
          if (!completer.isCompleted) {
            final fallbackOk = await _showFallbackMockDialog(context, rewardDescription: rewardDescription);
            completer.complete(fallbackOk);
          }
        },
      );
    } catch (e) {
      debugPrint('Exception showing rewarded ad: $e, displaying fallback');
      if (!completer.isCompleted) {
        final fallbackOk = await _showFallbackMockDialog(context, rewardDescription: rewardDescription);
        completer.complete(fallbackOk);
      }
    }

    return completer.future;
  }

  Future<bool> _showFallbackMockDialog(BuildContext context, {required String rewardDescription}) async {
    bool result = false;
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _RewardedAdMockDialog(rewardDescription: rewardDescription),
    ).then((val) {
      if (val == true) result = true;
    });
    return result;
  }
}

class _RewardedAdMockDialog extends StatefulWidget {
  final String rewardDescription;
  const _RewardedAdMockDialog({required this.rewardDescription});

  @override
  State<_RewardedAdMockDialog> createState() => _RewardedAdMockDialogState();
}

class _RewardedAdMockDialogState extends State<_RewardedAdMockDialog> {
  int _secondsLeft = 3;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  void _startCountdown() async {
    while (_secondsLeft > 0) {
      await Future.delayed(const Duration(seconds: 1));
      if (mounted) {
        setState(() {
          _secondsLeft--;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.black.withValues(alpha: 0.9),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade700,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text('ADVERTISEMENT', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                ),
                Text(
                  _secondsLeft > 0 ? 'Reward in ${_secondsLeft}s' : 'Reward ready!',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Container(
              height: 140,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.blueGrey.shade900,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.blueAccent.withValues(alpha: 0.5)),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.rocket_launch_rounded, size: 50, color: Colors.cyanAccent),
                  const SizedBox(height: 12),
                  Text(
                    widget.rewardDescription,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _secondsLeft == 0 ? () => Navigator.of(context).pop(true) : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: _secondsLeft == 0 ? Colors.green : Colors.grey.shade800,
                minimumSize: const Size(double.infinity, 48),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: Text(
                _secondsLeft == 0 ? 'CLAIM REWARD' : 'WATCHING AD ($_secondsLeft)',
                style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
