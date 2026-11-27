import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../game/game_state.dart';
import '../services/sound_service.dart';

class ProgressShareService {
  static const String appStoreUrl = 'https://apps.apple.com/us/app/id6837964308';

  /// Captures the widget attached to [repaintBoundaryKey] as a PNG image and shares it
  /// along with an engaging game progress summary and App Store link.
  static Future<void> shareGameProgress({
    required BuildContext context,
    required GlobalKey repaintBoundaryKey,
    required GameState gs,
  }) async {
    SoundService().hapticLight();

    // 1. Generate text message
    final shareMessage = _buildProgressMessage(gs);

    // Compute share origin rect for iPad / macOS popover
    Rect? shareOrigin;
    try {
      final box = context.findRenderObject() as RenderBox?;
      if (box != null && box.hasSize) {
        final pos = box.localToGlobal(Offset.zero);
        shareOrigin = pos & box.size;
      }
    } catch (_) {}

    try {
      // 2. Try to capture screenshot from RepaintBoundary
      Uint8List? imageBytes;
      final boundary = repaintBoundaryKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary != null) {
        final image = await boundary.toImage(pixelRatio: 2.0);
        final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
        if (byteData != null) {
          imageBytes = byteData.buffer.asUint8List();
        }
      }

      if (imageBytes != null && !kIsWeb) {
        final tempDir = await getTemporaryDirectory();
        final filePath = '${tempDir.path}/airmerge_progress_${DateTime.now().millisecondsSinceEpoch}.png';
        final file = File(filePath);
        await file.writeAsBytes(imageBytes);

        final xFile = XFile(filePath, mimeType: 'image/png', name: 'AirMerge_Progress.png');

        await SharePlus.instance.share(
          ShareParams(
            files: [xFile],
            text: shareMessage,
            subject: '✈️ AirMerge Fleet Progress - Check out my Airline!',
            sharePositionOrigin: shareOrigin,
          ),
        );
        return;
      }
    } catch (e) {
      debugPrint('Error sharing screenshot with file: $e');
    }

    // Fallback: share text with link directly
    try {
      await SharePlus.instance.share(
        ShareParams(
          text: shareMessage,
          subject: '✈️ AirMerge Fleet Progress - Check out my Airline!',
          sharePositionOrigin: shareOrigin,
        ),
      );
    } catch (e) {
      debugPrint('Fallback share error: $e');
    }
  }

  static String _buildProgressMessage(GameState gs) {
    final highestLevel = gs.highestDiscoveredLevel;
    final trackCount = gs.trackPlanes.length;
    final coins = gs.goldCoins;
    final gems = gs.diamonds;

    return '''✈️ Look at my Airline Empire in AirMerge! 🚀

🌟 Level $highestLevel Flagship Aircraft Unlocked!
🛩️ $trackCount High-Speed Planes Cruising the Track
💰 Current Treasury: ${coins.toInt()} Gold Coins & $gems 💎 Diamonds!

Can you build a faster fleet and master the aerobatic maneuvers? 
Download and race now: $appStoreUrl''';
  }
}
