import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class SaveService {
  static const String _kSaveKey = 'air_merge_save_data_v4';

  Future<Map<String, dynamic>?> loadGame() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kSaveKey);
      if (raw != null && raw.isNotEmpty) {
        return jsonDecode(raw) as Map<String, dynamic>;
      }
    } catch (e) {
      // Ignore or log error
    }
    return null;
  }

  Future<void> saveGame(Map<String, dynamic> data) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kSaveKey, jsonEncode(data));
    } catch (e) {
      // Ignore
    }
  }

  Future<void> resetGame() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kSaveKey);
  }
}
