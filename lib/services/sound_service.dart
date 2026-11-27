import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class SoundService {
  static final SoundService _instance = SoundService._internal();
  factory SoundService() => _instance;
  SoundService._internal();

  final AudioPlayer _audioPlayer = AudioPlayer();
  bool soundEnabled = true;
  bool hapticsEnabled = true;

  void toggleSound() {
    soundEnabled = !soundEnabled;
  }

  void toggleHaptics() {
    hapticsEnabled = !hapticsEnabled;
  }

  // ---- Haptics Feedback Methods ----
  void hapticLight() {
    if (!hapticsEnabled || kIsWeb) return;
    try {
      HapticFeedback.lightImpact();
    } catch (_) {}
  }

  void hapticMedium() {
    if (!hapticsEnabled || kIsWeb) return;
    try {
      HapticFeedback.mediumImpact();
    } catch (_) {}
  }

  void hapticHeavy() {
    if (!hapticsEnabled || kIsWeb) return;
    try {
      HapticFeedback.heavyImpact();
    } catch (_) {}
  }

  void hapticSelection() {
    if (!hapticsEnabled || kIsWeb) return;
    try {
      HapticFeedback.selectionClick();
    } catch (_) {}
  }

  void hapticSuccess() {
    if (!hapticsEnabled || kIsWeb) return;
    try {
      HapticFeedback.mediumImpact();
      Future.delayed(const Duration(milliseconds: 100), () {
        HapticFeedback.heavyImpact();
      });
    } catch (_) {}
  }

  // ---- Audio SFX Methods ----
  Future<void> playMergeSound() async {
    hapticMedium();
    if (!soundEnabled || kIsWeb) return;
    try {
      await _audioPlayer.stop();
    } catch (_) {}
  }

  Future<void> playCoinSound() async {
    hapticLight();
    if (!soundEnabled || kIsWeb) return;
    try {} catch (_) {}
  }

  Future<void> playLevelUpSound() async {
    hapticSuccess();
    if (!soundEnabled || kIsWeb) return;
    try {} catch (_) {}
  }
}
