import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../game/game_state.dart';

/// Cosmic colors for aircraft tier particles and sparkles
const List<Color> _kTierColors = [
  Color(0xFF00E5FF), // Cyan
  Color(0xFFFFD700), // Gold
  Color(0xFFFF4081), // Pink / Magenta
  Color(0xFF7C4DFF), // Purple
  Color(0xFF00E676), // Lime Green
  Color(0xFFFF9100), // Orange
];

Color getMergeColor(int level) {
  return _kTierColors[(level - 1) % _kTierColors.length];
}

class MergeEffectsLayer extends StatefulWidget {
  final int cols;
  final int rows;

  const MergeEffectsLayer({
    super.key,
    this.cols = 3,
    this.rows = 4,
  });

  @override
  State<MergeEffectsLayer> createState() => _MergeEffectsLayerState();
}

class _MergeEffectsLayerState extends State<MergeEffectsLayer> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  int _lastHandledId = -1;
  _BurstData? _active;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..addListener(() {
        if (mounted) setState(() {});
      });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _trigger(MergeEvent ev, Size size) {
    _lastHandledId = ev.id;
    final int toIdx = ev.to;
    final int c = toIdx % widget.cols;
    final int r = toIdx ~/ widget.cols;

    final double cellW = size.width / widget.cols;
    final double cellH = size.height / widget.rows;
    final Offset center = Offset(
      c * cellW + cellW / 2,
      r * cellH + cellH / 2,
    );

    final Color color = getMergeColor(ev.level);
    _active = _BurstData(
      center: center,
      color: color,
      level: ev.level,
      isRecord: ev.isRecord,
    );

    if (ev.isRecord) {
      HapticFeedback.heavyImpact();
      _ctrl.duration = const Duration(milliseconds: 950);
    } else {
      HapticFeedback.lightImpact();
      _ctrl.duration = const Duration(milliseconds: 650);
    }

    _ctrl.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    final MergeEvent? ev = context.select<GameState, MergeEvent?>((s) => s.lastMerge);

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        if (ev != null && ev.id != _lastHandledId && size.width > 0 && size.height > 0) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _trigger(ev, size);
          });
        }

        if (_active == null || !_ctrl.isAnimating) {
          return const SizedBox.expand();
        }

        return IgnorePointer(
          child: CustomPaint(
            size: size,
            painter: _BurstPainter(
              progress: _ctrl.value,
              data: _active!,
            ),
          ),
        );
      },
    );
  }
}

class _BurstData {
  final Offset center;
  final Color color;
  final int level;
  final bool isRecord;
  late final List<_Sparkle> particles;

  _BurstData({
    required this.center,
    required this.color,
    required this.level,
    required this.isRecord,
  }) {
    final rnd = Random();
    final int count = isRecord ? 22 : 14;
    particles = List.generate(count, (i) {
      final angle = rnd.nextDouble() * 2 * pi;
      final speed = rnd.nextDouble() * 110 + 60;
      final bool isStar = (i % 3 == 0);
      return _Sparkle(
        vx: cos(angle) * speed,
        vy: sin(angle) * speed,
        size: rnd.nextDouble() * 4 + 3,
        isStar: isStar,
        color: (i % 2 == 0) ? color : Colors.white,
      );
    });
  }
}

class _Sparkle {
  final double vx;
  final double vy;
  final double size;
  final bool isStar;
  final Color color;

  _Sparkle({
    required this.vx,
    required this.vy,
    required this.size,
    required this.isStar,
    required this.color,
  });
}

class _BurstPainter extends CustomPainter {
  final double progress;
  final _BurstData data;

  _BurstPainter({required this.progress, required this.data});

  @override
  void paint(Canvas canvas, Size size) {
    final Offset c = data.center;

    // 1. Initial White Flash (peaks at 12%, then fades to 0 at 30%)
    if (progress < 0.30) {
      final double flashAlpha = progress < 0.12
          ? (progress / 0.12)
          : (1.0 - (progress - 0.12) / 0.18);
      final flashPaint = Paint()
        ..color = Colors.white.withValues(alpha: (flashAlpha * 0.75).clamp(0.0, 1.0))
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18);
      canvas.drawCircle(c, 42 + progress * 50, flashPaint);
    }

    // 2. Expanding Shockwave Rings (2 for standard, 3 for record)
    final int ringCount = data.isRecord ? 3 : 2;
    for (int i = 0; i < ringCount; i++) {
      final double ringOffset = i * 0.12;
      final double ringP = ((progress - ringOffset) / (1.0 - ringOffset)).clamp(0.0, 1.0);
      if (ringP > 0.0 && ringP < 1.0) {
        final double radius = (ringP * 65.0) + (i * 8.0);
        final double alpha = (1.0 - ringP).clamp(0.0, 1.0);
        final ringPaint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = (2.8 * (1.0 - ringP * 0.6)).clamp(0.8, 2.8)
          ..color = (i == 0 ? Colors.white : data.color).withValues(alpha: alpha * 0.85);
        canvas.drawCircle(c, radius, ringPaint);
      }
    }

    // 3. Sparkling Particles falling with Gravity
    final double t = progress;
    final double gravity = 180.0;
    for (final p in data.particles) {
      final double x = c.dx + p.vx * t;
      final double y = c.dy + p.vy * t + 0.5 * gravity * t * t;
      final double pAlpha = (1.0 - t).clamp(0.0, 1.0);

      final paint = Paint()
        ..color = p.color.withValues(alpha: pAlpha)
        ..style = PaintingStyle.fill;

      if (p.isStar) {
        _drawStar(canvas, Offset(x, y), p.size * (1.0 - t * 0.4), paint);
      } else {
        canvas.drawCircle(Offset(x, y), p.size * (1.0 - t * 0.4), paint);
      }
    }

    // 4. Record Level Floating Banner: "NEW! Lv N"
    if (data.isRecord && progress > 0.05) {
      final double bannerP = ((progress - 0.05) / 0.95).clamp(0.0, 1.0);
      final double yOffset = -25.0 - (bannerP * 45.0);
      final double bannerAlpha = bannerP < 0.2
          ? (bannerP / 0.2)
          : (bannerP > 0.7 ? (1.0 - (bannerP - 0.7) / 0.3) : 1.0);

      final textSpan = TextSpan(
        text: 'NEW! Lv ${data.level}',
        style: TextStyle(
          color: Colors.amberAccent.withValues(alpha: bannerAlpha.clamp(0.0, 1.0)),
          fontSize: 13,
          fontWeight: FontWeight.w900,
          letterSpacing: 1.2,
          shadows: [
            Shadow(
              color: Colors.black.withValues(alpha: bannerAlpha * 0.8),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
            Shadow(
              color: Colors.amber.withValues(alpha: bannerAlpha * 0.6),
              blurRadius: 8,
            ),
          ],
        ),
      );
      final tp = TextPainter(
        text: textSpan,
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(c.dx - tp.width / 2, c.dy + yOffset));
    }
  }

  void _drawStar(Canvas canvas, Offset center, double size, Paint paint) {
    final Path path = Path();
    for (int i = 0; i < 4; i++) {
      final double outerAngle = i * (pi / 2);
      final double innerAngle = outerAngle + (pi / 4);
      final double ox = center.dx + cos(outerAngle) * size;
      final double oy = center.dy + sin(outerAngle) * size;
      final double ix = center.dx + cos(innerAngle) * (size * 0.35);
      final double iy = center.dy + sin(innerAngle) * (size * 0.35);

      if (i == 0) {
        path.moveTo(ox, oy);
      } else {
        path.lineTo(ox, oy);
      }
      path.lineTo(ix, iy);
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _BurstPainter old) =>
      old.progress != progress || old.data != data;
}
