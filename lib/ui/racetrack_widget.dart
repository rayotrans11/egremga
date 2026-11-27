import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../game/config.dart';
import '../game/game_state.dart';
import 'plane_artwork.dart';

class RacetrackWidget extends StatefulWidget {
  final List<TrackPlane> planes;

  const RacetrackWidget({super.key, required this.planes});

  static Path getTrackPath(double w, double h) {
    final marginX = w * 0.08;
    final marginY = h * 0.04;
    final rect = Rect.fromLTRB(marginX, marginY, w - marginX, h - marginY);
    final radius = Radius.circular(rect.width * 0.48);

    return Path()..addRRect(RRect.fromRectAndRadius(rect, radius));
  }

  static PosAngle getPositionAndAngle(Path path, double progress) {
    final pms = path.computeMetrics().toList();
    if (pms.isEmpty) return PosAngle(Offset.zero, 0);

    final pm = pms.first;
    final dist = (progress.clamp(0.0, 1.0)) * pm.length;
    final tangent = pm.getTangentForOffset(dist);

    if (tangent == null) return PosAngle(Offset.zero, 0);

    final angle = atan2(tangent.vector.dy, tangent.vector.dx);
    return PosAngle(tangent.position, angle);
  }

  @override
  State<RacetrackWidget> createState() => _RacetrackWidgetState();
}

class _RacetrackWidgetState extends State<RacetrackWidget> with SingleTickerProviderStateMixin {
  late AnimationController _arrowAnim;
  final List<_SkywritingPoint> _trackSkywriting = [];

  @override
  void initState() {
    super.initState();
    _arrowAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _arrowAnim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gs = context.watch<GameState>();

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;
        final trackPath = RacetrackWidget.getTrackPath(w, h);

        // Find if any plane is currently doing a maneuver on the track
        TrackPlane? maneuveringPlane;
        for (final p in widget.planes) {
          if (p.activeManeuver != null) {
            maneuveringPlane = p;
            break;
          }
        }

        // Collect skywriting trail point for maneuvering plane
        if (maneuveringPlane != null) {
          final posAngle = _calculatePlaneManeuverTransform(maneuveringPlane, trackPath, w, h);
          final hue = (maneuveringPlane.maneuverProgress * 360.0) % 360.0;
          final color = HSVColor.fromAHSV(1.0, hue, 0.9, 1.0).toColor();
          _trackSkywriting.add(_SkywritingPoint(
            pos: posAngle.offset,
            color: color,
            time: DateTime.now(),
          ));
          // Fade points older than 7 seconds or cap list
          final cutoff = DateTime.now().subtract(const Duration(seconds: 7));
          _trackSkywriting.removeWhere((p) => p.time.isBefore(cutoff));
        } else if (_trackSkywriting.isNotEmpty) {
          // Fade out lingering vapor trail
          _trackSkywriting.removeWhere((p) => p.time.isBefore(DateTime.now().subtract(const Duration(seconds: 3))));
        }

        return Stack(
          children: [
            // Base track painting with current Airport Skin colors
            Positioned.fill(
              child: CustomPaint(
                painter: TrackPainter(
                  tarmacColor: gs.currentSkin.tarmacColor,
                  curbColor: gs.currentSkin.curbColor,
                  lineGlowColor: gs.currentSkin.lineGlowColor,
                ),
              ),
            ),

            // Track skywriting vapor line layer
            if (_trackSkywriting.isNotEmpty)
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _TrackSkywritingPainter(points: _trackSkywriting),
                  ),
                ),
              ),

            // Glowing Aerobatic Gates along the track if a maneuver is active
            if (maneuveringPlane != null)
              ..._buildManeuverGates(maneuveringPlane, trackPath, w, h, gs),

            // Full-screen tap zone when maneuver is active for gate timing
            if (maneuveringPlane != null)
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: () {
                    gs.tapTrackManeuverGate();
                  },
                ),
              ),

            // Track wide drop target so dragging a plane anywhere onto the track area puts it into race
            Positioned.fill(
              child: DragTarget<int>(
                onWillAcceptWithDetails: (details) {
                  final slotIndex = details.data;
                  if (slotIndex < 0 || slotIndex >= gs.slots.length) return false;
                  final s = gs.slots[slotIndex];
                  return !s.isEmpty && !s.isGiftBox && !s.isRacing;
                },
                onAcceptWithDetails: (details) {
                  gs.launchPlaneToRace(details.data);
                },
                builder: (context, candidates, rejected) {
                  return const SizedBox.expand();
                },
              ),
            ),

            // Track FINISH line flag & reward label on the right side
            Positioned(
              right: w * 0.04,
              top: h * 0.46,
              child: _buildFinishLine(),
            ),

            // Enlarged Track START line with DragTarget & Animated pulsating arrow on the opposite left side
            Positioned(
              left: w * 0.015,
              top: h * 0.38,
              child: _buildStartLineTarget(context, gs),
            ),

            // Animated flying planes on the track
            for (final plane in widget.planes)
              _buildTrackPlane(plane, trackPath, w, h, context),

            // Gate hit timing popup banner ("PERFECT!" / "GOOD!")
            if (gs.lastGateFeedback != null && gs.lastGateFeedbackTime != null)
              _buildGateFeedbackOverlay(gs, w, h),

            // Maneuver HUD banner above track while active
            if (maneuveringPlane != null)
              _buildManeuverTrackHud(maneuveringPlane, gs, w),

            // Dramatic Coin Blow Animation & Floating Reward when planes touch Finish Line
            for (final pop in gs.coinPops)
              Positioned(
                right: w * 0.08,
                top: (h * 0.50),
                child: IgnorePointer(
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: [
                      // Radiating coin and star particles bursting outward
                      for (final p in pop.particles)
                        Positioned(
                          left: p.x,
                          top: p.y,
                          child: Opacity(
                            opacity: (p.opacity * pop.opacity).clamp(0.0, 1.0),
                            child: Transform.rotate(
                              angle: p.rotation,
                              child: p.isStar
                                  ? Icon(
                                      Icons.star_rounded,
                                      color: Colors.yellowAccent,
                                      size: p.size,
                                      shadows: const [
                                        Shadow(color: Colors.amber, blurRadius: 8),
                                      ],
                                    )
                                  : Container(
                                      width: p.size,
                                      height: p.size,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        gradient: const RadialGradient(
                                          colors: [
                                            Color(0xFFFFEE55),
                                            Color(0xFFFFB300),
                                            Color(0xFFE65100),
                                          ],
                                          stops: [0.2, 0.7, 1.0],
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.amber.withValues(alpha: 0.6),
                                            blurRadius: 6,
                                            spreadRadius: 1,
                                          ),
                                        ],
                                        border: Border.all(
                                          color: const Color(0xFFFFF9C4),
                                          width: 1,
                                        ),
                                      ),
                                      child: const Center(
                                        child: Text(
                                          '★',
                                          style: TextStyle(
                                            color: Color(0xFFFFF8E1),
                                            fontSize: 7,
                                            fontWeight: FontWeight.bold,
                                            height: 1.0,
                                          ),
                                        ),
                                      ),
                                    ),
                            ),
                          ),
                        ),

                      // Bouncy floating '+amount' badge with glow
                      Transform.translate(
                        offset: Offset(0, pop.offsetY),
                        child: Transform.scale(
                          scale: pop.scale.clamp(0.5, 1.25),
                          child: Opacity(
                            opacity: pop.opacity.clamp(0.0, 1.0),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.75),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: Colors.amberAccent.withValues(alpha: 0.8),
                                  width: 1.2,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.amber.withValues(alpha: 0.5),
                                    blurRadius: 10,
                                    spreadRadius: 2,
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.monetization_on, color: Colors.amber, size: 16),
                                  const SizedBox(width: 3),
                                  Text(
                                    '+${formatNumber(pop.amount)}',
                                    style: const TextStyle(
                                      color: Colors.amberAccent,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 13,
                                      shadows: [
                                        Shadow(color: Colors.black, blurRadius: 4, offset: Offset(1, 1)),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  List<Widget> _buildManeuverGates(TrackPlane tp, Path trackPath, double w, double h, GameState gs) {
    final widgets = <Widget>[];
    final gatePositions = [0.20, 0.42, 0.65, 0.88];

    for (int i = 0; i < gatePositions.length; i++) {
      final gp = gatePositions[i];
      // Compute offset on the maneuver trajectory
      final simulatedPlane = TrackPlane(
        id: tp.id,
        level: tp.level,
        progress: (tp.progress - (tp.maneuverProgress * 0.4) + (gp * 0.4)) % 1.0,
        activeManeuver: tp.activeManeuver,
        maneuverProgress: gp,
      );
      final posAngle = _calculatePlaneManeuverTransform(simulatedPlane, trackPath, w, h);
      final isHit = gs.maneuverHitGates.contains(i);

      widgets.add(
        Positioned(
          left: posAngle.offset.dx - 18,
          top: posAngle.offset.dy - 18,
          child: IgnorePointer(
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isHit ? Colors.greenAccent : Colors.amberAccent,
                  width: 2.4,
                ),
                boxShadow: [
                  BoxShadow(
                    color: (isHit ? Colors.greenAccent : Colors.amberAccent).withValues(alpha: 0.6),
                    blurRadius: 12,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Center(
                child: Icon(
                  isHit ? Icons.check_circle_rounded : Icons.radio_button_checked_rounded,
                  color: isHit ? Colors.greenAccent : Colors.white,
                  size: 16,
                ),
              ),
            ),
          ),
        ),
      );
    }
    return widgets;
  }

  Widget _buildGateFeedbackOverlay(GameState gs, double w, double h) {
    final elapsed = DateTime.now().difference(gs.lastGateFeedbackTime!).inMilliseconds;
    if (elapsed > 1100) return const SizedBox.shrink();

    final opacity = (1.0 - (elapsed / 1100.0)).clamp(0.0, 1.0);
    final isPerfect = gs.lastGateFeedback == 'PERFECT!';

    return Positioned(
      top: h * 0.32,
      left: 0,
      right: 0,
      child: IgnorePointer(
        child: Center(
          child: Opacity(
            opacity: opacity,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.black87,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isPerfect ? Colors.amberAccent : Colors.cyanAccent,
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: (isPerfect ? Colors.amberAccent : Colors.cyanAccent).withValues(alpha: 0.7),
                    blurRadius: 16,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Text(
                gs.lastGateFeedback!,
                style: TextStyle(
                  color: isPerfect ? Colors.amberAccent : Colors.cyanAccent,
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                  letterSpacing: 1.5,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildManeuverTrackHud(TrackPlane tp, GameState gs, double w) {
    return Positioned(
      top: 6,
      left: w * 0.15,
      right: w * 0.15,
      child: IgnorePointer(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF00E5FF), Color(0xFF7C4DFF)],
            ),
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: Colors.cyanAccent.withValues(alpha: 0.5),
                blurRadius: 10,
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(tp.activeManeuver!.icon, color: Colors.white, size: 16),
              const SizedBox(width: 6),
              Text(
                '${tp.activeManeuver!.title.toUpperCase()} • TAP GATES! (${gs.maneuverHitGates.length}/4)',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 10.5,
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  _ManeuverTransform _calculatePlaneManeuverTransform(
    TrackPlane plane,
    Path trackPath,
    double w,
    double h,
  ) {
    final basePosAngle = RacetrackWidget.getPositionAndAngle(trackPath, plane.progress);
    if (plane.activeManeuver == null) {
      return _ManeuverTransform(
        offset: basePosAngle.offset,
        headingAngle: basePosAngle.angle + (pi / 2),
        rollAngle: 0.0,
        scale: 1.0,
      );
    }

    final m = plane.activeManeuver!;
    final mp = plane.maneuverProgress;
    double dx = 0.0;
    double dy = 0.0;
    double extraHeading = 0.0;
    double rollAngle = 0.0;
    double scale = 1.0;

    // Normal vector perpendicular to track tangent
    final normalAngle = basePosAngle.angle + (pi / 2);
    final nx = cos(normalAngle);
    final ny = sin(normalAngle);

    switch (m.type) {
      case ManeuverType.loopTheLoop:
        // 360 degree vertical loop: plane swells, loops in circle offset from track, and dives back
        final loopPhase = mp * 2 * pi;
        final radius = 28.0;
        dx = -sin(loopPhase) * radius * nx;
        dy = -sin(loopPhase) * radius * ny;
        scale = 1.0 + (sin(mp * pi) * 0.45); // Swell during apex
        extraHeading = loopPhase;
        break;

      case ManeuverType.barrelRoll:
        // Helical corkscrew across flight path with 3 wing flips
        rollAngle = mp * 6 * pi;
        final sideWave = sin(mp * 4 * pi) * 22.0;
        dx = sideWave * nx;
        dy = sideWave * ny;
        scale = 1.0 + (sin(mp * pi * 2).abs() * 0.2);
        break;

      case ManeuverType.figure8:
        // Twin-loop infinity deviation
        final angle = mp * 2 * pi;
        final lemniscate = 28.0 * sin(2 * angle) / 2;
        dx = lemniscate * nx;
        dy = lemniscate * ny;
        extraHeading = cos(angle * 2) * 0.5;
        scale = 1.0 + (sin(mp * pi) * 0.25);
        break;

      case ManeuverType.skyHeart:
        // Heart cardioid loop in the center
        final angle = mp * 2 * pi;
        final hx = 16 * pow(sin(angle), 3);
        final hy = -(13 * cos(angle) - 5 * cos(2 * angle) - 2 * cos(3 * angle));
        dx = (hx / 16.0) * 32.0;
        dy = (hy / 16.0) * 26.0;
        scale = 1.1 + (sin(mp * pi) * 0.3);
        break;
    }

    return _ManeuverTransform(
      offset: Offset(basePosAngle.offset.dx + dx, basePosAngle.offset.dy + dy),
      headingAngle: basePosAngle.angle + (pi / 2) + extraHeading,
      rollAngle: rollAngle,
      scale: scale,
    );
  }

  Widget _buildFinishLine() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          decoration: BoxDecoration(
            color: Colors.black87,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: Colors.amberAccent, width: 1),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.flag_rounded, color: Colors.amber, size: 12),
              SizedBox(width: 2),
              Text(
                'FINISH',
                style: TextStyle(color: Colors.amber, fontSize: 8, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStartLineTarget(BuildContext context, GameState gs) {
    return DragTarget<int>(
      onWillAcceptWithDetails: (details) {
        final slotIndex = details.data;
        if (slotIndex < 0 || slotIndex >= gs.slots.length) return false;
        final s = gs.slots[slotIndex];
        return !s.isEmpty && !s.isGiftBox && !s.isRacing;
      },
      onAcceptWithDetails: (details) {
        gs.launchPlaneToRace(details.data);
      },
      builder: (context, candidates, rejected) {
        final isHovered = candidates.isNotEmpty;

        return AnimatedBuilder(
          animation: _arrowAnim,
          builder: (context, child) {
            final bounce = _arrowAnim.value * 8.0;

            return Container(
              width: 78,
              height: 110,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isHovered
                    ? Colors.greenAccent.withValues(alpha: 0.25)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(16),
                border: isHovered
                    ? Border.all(color: Colors.greenAccent, width: 2)
                    : null,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Transform.translate(
                    offset: Offset(0, -bounce),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: isHovered
                            ? Colors.greenAccent
                            : Colors.greenAccent.withValues(alpha: 0.9),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.greenAccent.withValues(alpha: 0.7),
                            blurRadius: 12 + (_arrowAnim.value * 8),
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.arrow_upward_rounded,
                        color: Colors.black,
                        size: 20,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                    decoration: BoxDecoration(
                      color: isHovered ? Colors.green.shade700 : Colors.black87,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isHovered ? Colors.white : Colors.greenAccent,
                        width: isHovered ? 2 : 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.greenAccent.withValues(alpha: 0.5),
                          blurRadius: 8,
                        ),
                      ],
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.play_arrow_rounded, color: Colors.greenAccent, size: 15),
                        Text(
                          'START',
                          style: TextStyle(
                            color: Colors.greenAccent,
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildTrackPlane(
    TrackPlane plane,
    Path trackPath,
    double w,
    double h,
    BuildContext context,
  ) {
    final transform = _calculatePlaneManeuverTransform(plane, trackPath, w, h);

    return Positioned(
      left: transform.offset.dx - 28,
      top: transform.offset.dy - 28,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          final gs = context.read<GameState>();
          if (plane.activeManeuver != null) {
            gs.tapTrackManeuverGate();
          } else {
            gs.tapTurboBoostPlane(plane.id);
          }
        },
        child: Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..rotateZ(transform.headingAngle)
            ..rotateY(transform.rollAngle),
          child: Transform.scale(
            scale: transform.scale,
            child: SizedBox(
              width: 56,
              height: 56,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (plane.activeManeuver != null)
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.cyanAccent.withValues(alpha: 0.75),
                            blurRadius: 18,
                            spreadRadius: 3,
                          ),
                        ],
                      ),
                    ),
                  PlaneArtwork(
                    level: plane.level,
                    size: 56,
                    isFlying: true,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class PosAngle {
  final Offset offset;
  final double angle;
  PosAngle(this.offset, this.angle);
}

class _ManeuverTransform {
  final Offset offset;
  final double headingAngle;
  final double rollAngle;
  final double scale;
  _ManeuverTransform({
    required this.offset,
    required this.headingAngle,
    required this.rollAngle,
    required this.scale,
  });
}

class _SkywritingPoint {
  final Offset pos;
  final Color color;
  final DateTime time;
  _SkywritingPoint({required this.pos, required this.color, required this.time});
}

class _TrackSkywritingPainter extends CustomPainter {
  final List<_SkywritingPoint> points;
  _TrackSkywritingPainter({required this.points});

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;

    for (int i = 1; i < points.length; i++) {
      final p1 = points[i - 1];
      final p2 = points[i];

      final paintLine = Paint()
        ..color = p2.color.withValues(alpha: 0.85)
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 5.0;

      final paintGlow = Paint()
        ..color = p2.color.withValues(alpha: 0.35)
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 12.0
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);

      canvas.drawLine(p1.pos, p2.pos, paintGlow);
      canvas.drawLine(p1.pos, p2.pos, paintLine);
    }
  }

  @override
  bool shouldRepaint(covariant _TrackSkywritingPainter oldDelegate) => true;
}

class TrackPainter extends CustomPainter {
  final Color tarmacColor;
  final Color curbColor;
  final Color lineGlowColor;

  TrackPainter({
    required this.tarmacColor,
    required this.curbColor,
    required this.lineGlowColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final trackPath = RacetrackWidget.getTrackPath(w, h);

    // Track curb outline (outer neon border)
    final curbPaint = Paint()
      ..color = curbColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 38.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(trackPath, curbPaint);

    // Tarmac asphalt surface
    final tarmacPaint = Paint()
      ..color = tarmacColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 32.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(trackPath, tarmacPaint);

    // Center runway dash line
    final dashPaint = Paint()
      ..color = lineGlowColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    final metrics = trackPath.computeMetrics().toList();
    if (metrics.isNotEmpty) {
      final m = metrics.first;
      final len = m.length;
      const dashLen = 8.0;
      const gapLen = 8.0;
      double dist = 0.0;
      while (dist < len) {
        final end = min(dist + dashLen, len);
        final extract = m.extractPath(dist, end);
        canvas.drawPath(extract, dashPaint);
        dist += dashLen + gapLen;
      }
    }

    _drawCheckeredFinishLine(canvas, w, h);
    _drawCheckeredStartLine(canvas, w, h);
  }

  void _drawCheckeredFinishLine(Canvas canvas, double w, double h) {
    final x = w * 0.92;
    final y = h * 0.50;

    final paintWhite = Paint()..color = Colors.white;
    final paintBlack = Paint()..color = Colors.black;

    const blockSize = 4.0;
    for (int row = -4; row <= 4; row++) {
      for (int col = -1; col <= 1; col++) {
        final p = ((row + col) % 2 == 0) ? paintWhite : paintBlack;
        canvas.drawRect(
          Rect.fromLTWH(x + (col * blockSize) - 4, y + (row * blockSize), blockSize, blockSize),
          p,
        );
      }
    }
  }

  void _drawCheckeredStartLine(Canvas canvas, double w, double h) {
    final x = w * 0.08;
    final y = h * 0.50;

    final paintGreen = Paint()..color = Colors.greenAccent;
    final paintBlack = Paint()..color = Colors.black;

    const blockSize = 4.0;
    for (int row = -4; row <= 4; row++) {
      for (int col = -1; col <= 1; col++) {
        final p = ((row + col) % 2 == 0) ? paintGreen : paintBlack;
        canvas.drawRect(
          Rect.fromLTWH(x + (col * blockSize) - 15, y + (row * blockSize), blockSize, blockSize),
          p,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
