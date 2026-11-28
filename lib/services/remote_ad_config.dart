import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class RemoteAdConfig {
  /// Default fallback frequencies
  static const int defaultMergeOrBuyThreshold = 2;
  static const int defaultActionButtonThreshold = 4;
  static const bool defaultAdsEnabled = true;

  // Remote config endpoints: You can use a GitHub Raw URL or any free JSON endpoint (e.g. GitHub Gist, Firebase, or your own server)
  // Format example:
  // {
  //   "merge_or_buy_threshold": 2,
  //   "action_button_threshold": 4,
  //   "ads_enabled": true
  // }
  static String remoteConfigUrl = 'https://raw.githubusercontent.com/rayotrans11/egremga/main/ad_config.json';

  static int mergeOrBuyThreshold = defaultMergeOrBuyThreshold;
  static int actionButtonThreshold = defaultActionButtonThreshold;
  static bool adsEnabled = defaultAdsEnabled;

  /// Loads cached config from SharedPreferences and fetches fresh values from remote
  static Future<void> loadConfig() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      mergeOrBuyThreshold = prefs.getInt('remote_merge_buy_thresh') ?? defaultMergeOrBuyThreshold;
      actionButtonThreshold = prefs.getInt('remote_action_btn_thresh') ?? defaultActionButtonThreshold;
      adsEnabled = prefs.getBool('remote_ads_enabled') ?? defaultAdsEnabled;
    } catch (e) {
      debugPrint('Error loading cached ad config: $e');
    }

    // Fetch fresh config in the background
    _fetchRemoteConfig();
  }

  static Future<void> _fetchRemoteConfig() async {
    try {
      final uri = Uri.parse(remoteConfigUrl);
      final response = await http.get(uri).timeout(const Duration(seconds: 4));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;

        if (data.containsKey('merge_or_buy_threshold')) {
          mergeOrBuyThreshold = (data['merge_or_buy_threshold'] as num).toInt();
        }
        if (data.containsKey('action_button_threshold')) {
          actionButtonThreshold = (data['action_button_threshold'] as num).toInt();
        }
        if (data.containsKey('ads_enabled')) {
          adsEnabled = data['ads_enabled'] as bool;
        }

        // Cache for offline/instant next boot
        final prefs = await SharedPreferences.getInstance();
        await prefs.setInt('remote_merge_buy_thresh', mergeOrBuyThreshold);
        await prefs.setInt('remote_action_btn_thresh', actionButtonThreshold);
        await prefs.setBool('remote_ads_enabled', adsEnabled);

        debugPrint('Successfully synced Remote Ad Config: mergeThreshold=$mergeOrBuyThreshold, actionThreshold=$actionButtonThreshold, adsEnabled=$adsEnabled');
      }
    } catch (e) {
      debugPrint('Remote ad config fetch skipped or failed (using cached/defaults): $e');
    }
  }
}
