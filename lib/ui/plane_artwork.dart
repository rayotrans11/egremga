import 'dart:math';
import 'package:flutter/material.dart';

class PlaneArtwork extends StatefulWidget {
  final int level;
  final double size;
  final bool isFlying;

  const PlaneArtwork({
    super.key,
    required this.level,
    this.size = 64,
    this.isFlying = false,
  });

  @override
  State<PlaneArtwork> createState() => _PlaneArtworkState();
}

class _PlaneArtworkState extends State<PlaneArtwork> with SingleTickerProviderStateMixin {
  late AnimationController _flameController;

  @override
  void initState() {
    super.initState();
    _flameController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _flameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // If an AI-generated image asset exists for this level (levels 1 to 60), render it!
    if (widget.level >= 1 && widget.level <= 60) {
      final imageWidget = Image.asset(
        'assets/planes/plane_${widget.level}.png',
        width: widget.size,
        height: widget.size,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) {
          // Graceful fallback to procedural vector painting if asset fails
          return _buildVectorPlane(widget.isFlying ? _flameController.value : 0.0);
        },
      );

      if (widget.isFlying) {
        return SizedBox(
          width: widget.size,
          height: widget.size,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              // Animated custom energy jet flame coming out from the plane tail
              Positioned(
                top: widget.size * 0.44, // Anchors the flame nozzle right at the plane's tail
                child: AnimatedBuilder(
                  animation: _flameController,
                  builder: (context, child) {
                    final phase = _flameController.value;
                    final pulse = sin(phase * pi);
                    // Pulsating flame length and width flicker
                    final scaleX = 0.94 + (pulse * 0.09);
                    final scaleY = 0.92 + (pulse * 0.16);
                    final flameWidth = widget.size * 0.48;
                    final flameHeight = widget.size * 0.85;

                    return Transform.scale(
                      scaleX: scaleX,
                      scaleY: scaleY,
                      alignment: Alignment.topCenter,
                      child: Image.asset(
                        'assets/effects/jet_flame.png',
                        width: flameWidth,
                        height: flameHeight,
                        fit: BoxFit.contain,
                        errorBuilder: (ctx, err, stack) {
                          return CustomPaint(
                            size: Size(widget.size, widget.size),
                            painter: FlameOnlyPainter(flamePhase: phase),
                          );
                        },
                      ),
                    );
                  },
                ),
              ),

              // The plane aircraft body
              imageWidget,
            ],
          ),
        );
      }

      return SizedBox(
        width: widget.size,
        height: widget.size,
        child: imageWidget,
      );
    }

    if (widget.isFlying) {
      return AnimatedBuilder(
        animation: _flameController,
        builder: (context, child) {
          return _buildVectorPlane(_flameController.value);
        },
      );
    }

    return _buildVectorPlane(0.0);
  }

  Widget _buildVectorPlane(double flamePhase) {
    return CustomPaint(
      size: Size(widget.size, widget.size),
      painter: PlanePainter(
        level: widget.level,
        isFlying: widget.isFlying,
        flamePhase: flamePhase,
      ),
    );
  }
}

class PlanePainter extends CustomPainter {
  final int level;
  final bool isFlying;
  final double flamePhase;

  PlanePainter({
    required this.level,
    required this.isFlying,
    this.flamePhase = 0.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final center = Offset(w / 2, h / 2);

    // Color palette based on level
    final hue = (level * 53.0) % 360.0;
    final primaryColor = HSLColor.fromAHSL(1.0, hue, 0.85, 0.50).toColor();
    final secondaryColor = HSLColor.fromAHSL(1.0, (hue + 45) % 360, 0.90, 0.65).toColor();
    final darkAccent = HSLColor.fromAHSL(1.0, hue, 0.70, 0.30).toColor();
    final canopyColor = Colors.cyanAccent.shade200;

    canvas.save();
    canvas.translate(center.dx, center.dy);

    // Animated jet flame / trail coming off the plane tail
    if (isFlying) {
      _drawTailFlame(canvas, w, h);
    }

    // Categorize style by (level % 4)
    final planeType = level % 4;

    switch (planeType) {
      case 2:
        _drawHelicopter(canvas, w, h, primaryColor, secondaryColor, darkAccent, canopyColor);
        break;
      case 0:
        _drawJetFighter(canvas, w, h, primaryColor, secondaryColor, darkAccent, canopyColor);
        break;
      case 3:
        _drawSciFiShuttle(canvas, w, h, primaryColor, secondaryColor, darkAccent, canopyColor);
        break;
      case 1:
      default:
        _drawBiplane(canvas, w, h, primaryColor, secondaryColor, darkAccent, canopyColor);
        break;
    }

    canvas.restore();
  }

  void _drawTailFlame(Canvas canvas, double w, double h) {
    // Dynamic flicker length and width based on flamePhase
    final flicker = sin(flamePhase * pi);
    final flameLength = (h * 0.55) + (flicker * h * 0.25);
    final flameWidth = (w * 0.22) + (flicker * w * 0.06);
    final tailY = h * 0.20;

    // 1. Outer cyan glow vapor plume
    final plumePath = Path()
      ..moveTo(-flameWidth * 0.8, tailY)
      ..lineTo(flameWidth * 0.8, tailY)
      ..quadraticBezierTo(flameWidth * 0.9, tailY + flameLength * 0.6, 0, tailY + flameLength * 1.3)
      ..quadraticBezierTo(-flameWidth * 0.9, tailY + flameLength * 0.6, -flameWidth * 0.8, tailY)
      ..close();

    final plumePaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.cyanAccent.withValues(alpha: 0.85),
          Colors.lightBlueAccent.withValues(alpha: 0.45),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(-flameWidth, tailY, flameWidth * 2, flameLength * 1.4))
      ..style = PaintingStyle.fill;
    canvas.drawPath(plumePath, plumePaint);

    // 2. Middle fierce fire flame (Orange to Yellow/Cyan)
    final flamePath = Path()
      ..moveTo(-flameWidth * 0.5, tailY + 2)
      ..lineTo(flameWidth * 0.5, tailY + 2)
      ..quadraticBezierTo(flameWidth * 0.6, tailY + flameLength * 0.5, 0, tailY + flameLength)
      ..quadraticBezierTo(-flameWidth * 0.6, tailY + flameLength * 0.5, -flameWidth * 0.5, tailY + 2)
      ..close();

    final flamePaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.orangeAccent,
          Colors.amber,
          Colors.cyanAccent.withValues(alpha: 0.1),
        ],
      ).createShader(Rect.fromLTWH(-flameWidth * 0.6, tailY, flameWidth * 1.2, flameLength))
      ..style = PaintingStyle.fill;
    canvas.drawPath(flamePath, flamePaint);

    // 3. Bright white/cyan hot core
    final corePath = Path()
      ..moveTo(-flameWidth * 0.25, tailY + 2)
      ..lineTo(flameWidth * 0.25, tailY + 2)
      ..lineTo(0, tailY + flameLength * 0.55)
      ..close();

    final corePaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.white,
          Colors.cyanAccent.withValues(alpha: 0.8),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(-flameWidth * 0.3, tailY, flameWidth * 0.6, flameLength * 0.6))
      ..style = PaintingStyle.fill;
    canvas.drawPath(corePath, corePaint);
  }

  void _drawBiplane(
    Canvas canvas,
    double w,
    double h,
    Color primary,
    Color secondary,
    Color dark,
    Color canopy,
  ) {
    final scale = w / 70.0;

    // Main Wings (Top & Bottom)
    final wingPaint = Paint()..color = primary..style = PaintingStyle.fill;
    final wingBorder = Paint()..color = dark..style = PaintingStyle.stroke..strokeWidth = 2.0 * scale;

    // Upper Wing
    final upperWingRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(0, -6 * scale), width: 62 * scale, height: 14 * scale),
      Radius.circular(6 * scale),
    );
    canvas.drawRRect(upperWingRect, wingPaint);
    canvas.drawRRect(upperWingRect, wingBorder);

    // Wing accents (stripes)
    final stripePaint = Paint()..color = secondary..style = PaintingStyle.fill;
    canvas.drawRect(Rect.fromLTWH(-24 * scale, -13 * scale, 6 * scale, 14 * scale), stripePaint);
    canvas.drawRect(Rect.fromLTWH(18 * scale, -13 * scale, 6 * scale, 14 * scale), stripePaint);

    // Tail Wing
    final tailWingRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(0, 22 * scale), width: 28 * scale, height: 8 * scale),
      Radius.circular(4 * scale),
    );
    canvas.drawRRect(tailWingRect, wingPaint);
    canvas.drawRRect(tailWingRect, wingBorder);

    // Fuselage (Body)
    final bodyPaint = Paint()..color = Colors.white..style = PaintingStyle.fill;
    final bodyPath = Path()
      ..moveTo(0, -26 * scale) // Nose
      ..cubicTo(9 * scale, -22 * scale, 10 * scale, 14 * scale, 4 * scale, 26 * scale)
      ..lineTo(-4 * scale, 26 * scale)
      ..cubicTo(-10 * scale, 14 * scale, -9 * scale, -22 * scale, 0, -26 * scale)
      ..close();
    canvas.drawPath(bodyPath, bodyPaint);
    canvas.drawPath(bodyPath, wingBorder);

    // Nose Cone / Propeller Cap
    final nosePaint = Paint()..color = Colors.amber.shade700..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(0, -25 * scale), 4 * scale, nosePaint);

    // Cockpit / Canopy
    final cockpitPaint = Paint()..color = canopy..style = PaintingStyle.fill;
    final cockpitRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(0, -5 * scale), width: 10 * scale, height: 15 * scale),
      Radius.circular(5 * scale),
    );
    canvas.drawRRect(cockpitRect, cockpitPaint);
    canvas.drawRRect(cockpitRect, Paint()..color = Colors.white.withValues(alpha: 0.8)..style = PaintingStyle.stroke..strokeWidth = 1.5 * scale);
  }

  void _drawHelicopter(
    Canvas canvas,
    double w,
    double h,
    Color primary,
    Color secondary,
    Color dark,
    Color canopy,
  ) {
    final scale = w / 70.0;

    // Tail boom
    final tailPaint = Paint()..color = primary..style = PaintingStyle.fill;
    final strokePaint = Paint()..color = dark..style = PaintingStyle.stroke..strokeWidth = 2.0 * scale;

    final tailPath = Path()
      ..moveTo(-4 * scale, 4 * scale)
      ..lineTo(-2 * scale, 28 * scale)
      ..lineTo(2 * scale, 28 * scale)
      ..lineTo(4 * scale, 4 * scale)
      ..close();
    canvas.drawPath(tailPath, tailPaint);
    canvas.drawPath(tailPath, strokePaint);

    // Tail rotor
    final rotorPaint = Paint()..color = Colors.amber.shade600..style = PaintingStyle.fill;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(6 * scale, 28 * scale), width: 14 * scale, height: 4 * scale),
        Radius.circular(2 * scale),
      ),
      rotorPaint,
    );

    // Cabin
    final cabinPaint = Paint()..color = primary..style = PaintingStyle.fill;
    final cabinRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(0, 0), width: 28 * scale, height: 32 * scale),
      Radius.circular(12 * scale),
    );
    canvas.drawRRect(cabinRect, cabinPaint);
    canvas.drawRRect(cabinRect, strokePaint);

    // Side Skids
    final skidPaint = Paint()..color = Colors.grey.shade800..style = PaintingStyle.stroke..strokeWidth = 2.5 * scale;
    canvas.drawLine(Offset(-16 * scale, -10 * scale), Offset(-16 * scale, 14 * scale), skidPaint);
    canvas.drawLine(Offset(16 * scale, -10 * scale), Offset(16 * scale, 14 * scale), skidPaint);
    canvas.drawLine(Offset(-12 * scale, 2 * scale), Offset(-16 * scale, 2 * scale), skidPaint);
    canvas.drawLine(Offset(12 * scale, 2 * scale), Offset(16 * scale, 2 * scale), skidPaint);

    // Big Front Windshield
    final windshieldPaint = Paint()..color = canopy..style = PaintingStyle.fill;
    final windshieldRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(0, -6 * scale), width: 20 * scale, height: 14 * scale),
      Radius.circular(7 * scale),
    );
    canvas.drawRRect(windshieldRect, windshieldPaint);

    // Main Rotor Blades
    final bladePaint = Paint()
      ..color = secondary.withValues(alpha: 0.9)
      ..style = PaintingStyle.fill;
    final bladeBorder = Paint()..color = Colors.white.withValues(alpha: 0.9)..style = PaintingStyle.stroke..strokeWidth = 1.0 * scale;

    final blade1 = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(0, -3 * scale), width: 64 * scale, height: 6 * scale),
      Radius.circular(3 * scale),
    );
    canvas.drawRRect(blade1, bladePaint);
    canvas.drawRRect(blade1, bladeBorder);

    // Rotor Hub
    canvas.drawCircle(Offset(0, -3 * scale), 4 * scale, Paint()..color = Colors.amber.shade800);
  }

  void _drawJetFighter(
    Canvas canvas,
    double w,
    double h,
    Color primary,
    Color secondary,
    Color dark,
    Color canopy,
  ) {
    final scale = w / 70.0;
    final border = Paint()..color = dark..style = PaintingStyle.stroke..strokeWidth = 2.0 * scale;

    // Delta Swept Wings
    final wingPaint = Paint()..color = primary..style = PaintingStyle.fill;
    final wingPath = Path()
      ..moveTo(0, -10 * scale)
      ..lineTo(32 * scale, 12 * scale)
      ..lineTo(22 * scale, 18 * scale)
      ..lineTo(10 * scale, 15 * scale)
      ..lineTo(0, 24 * scale)
      ..lineTo(-10 * scale, 15 * scale)
      ..lineTo(-22 * scale, 18 * scale)
      ..lineTo(-32 * scale, 12 * scale)
      ..close();
    canvas.drawPath(wingPath, wingPaint);
    canvas.drawPath(wingPath, border);

    // Wing stripe decals
    final decalPaint = Paint()..color = secondary..style = PaintingStyle.fill;
    final leftDecal = Path()
      ..moveTo(-18 * scale, 5 * scale)
      ..lineTo(-28 * scale, 12 * scale)
      ..lineTo(-22 * scale, 15 * scale)
      ..lineTo(-14 * scale, 9 * scale)
      ..close();
    canvas.drawPath(leftDecal, decalPaint);

    final rightDecal = Path()
      ..moveTo(18 * scale, 5 * scale)
      ..lineTo(28 * scale, 12 * scale)
      ..lineTo(22 * scale, 15 * scale)
      ..lineTo(14 * scale, 9 * scale)
      ..close();
    canvas.drawPath(rightDecal, decalPaint);

    // Central Jet Fuselage
    final fuselagePaint = Paint()..color = Colors.white..style = PaintingStyle.fill;
    final fuselagePath = Path()
      ..moveTo(0, -28 * scale) // Needle nose
      ..lineTo(7 * scale, -8 * scale)
      ..lineTo(7 * scale, 22 * scale)
      ..lineTo(0, 26 * scale)
      ..lineTo(-7 * scale, 22 * scale)
      ..lineTo(-7 * scale, -8 * scale)
      ..close();
    canvas.drawPath(fuselagePath, fuselagePaint);
    canvas.drawPath(fuselagePath, border);

    // Jet Exhausts
    final thrusterPaint = Paint()..color = Colors.orange.shade800..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(-3.5 * scale, 23 * scale), 2.5 * scale, thrusterPaint);
    canvas.drawCircle(Offset(3.5 * scale, 23 * scale), 2.5 * scale, thrusterPaint);

    // Sleek Canopy
    final canopyPaint = Paint()..color = canopy..style = PaintingStyle.fill;
    final canopyPath = Path()
      ..moveTo(0, -20 * scale)
      ..lineTo(4 * scale, -7 * scale)
      ..lineTo(0, 2 * scale)
      ..lineTo(-4 * scale, -7 * scale)
      ..close();
    canvas.drawPath(canopyPath, canopyPaint);
    canvas.drawPath(canopyPath, Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 1.2 * scale);
  }

  void _drawSciFiShuttle(
    Canvas canvas,
    double w,
    double h,
    Color primary,
    Color secondary,
    Color dark,
    Color canopy,
  ) {
    final scale = w / 70.0;
    final border = Paint()..color = dark..style = PaintingStyle.stroke..strokeWidth = 2.0 * scale;

    // Forward Swept / Futuristic Twin Wings
    final wingPaint = Paint()..color = primary..style = PaintingStyle.fill;
    final wingPath = Path()
      ..moveTo(0, -18 * scale)
      ..lineTo(28 * scale, -10 * scale)
      ..lineTo(32 * scale, 6 * scale)
      ..lineTo(18 * scale, 16 * scale)
      ..lineTo(0, 12 * scale)
      ..lineTo(-18 * scale, 16 * scale)
      ..lineTo(-32 * scale, 6 * scale)
      ..lineTo(-28 * scale, -10 * scale)
      ..close();
    canvas.drawPath(wingPath, wingPaint);
    canvas.drawPath(wingPath, border);

    // Twin Wingtip Pods / Cannons
    final podPaint = Paint()..color = secondary..style = PaintingStyle.fill;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(-26 * scale, -2 * scale), width: 6 * scale, height: 16 * scale),
        Radius.circular(3 * scale),
      ),
      podPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(26 * scale, -2 * scale), width: 6 * scale, height: 16 * scale),
        Radius.circular(3 * scale),
      ),
      podPaint,
    );

    // Body
    final bodyPaint = Paint()..color = Colors.grey.shade100..style = PaintingStyle.fill;
    final bodyPath = Path()
      ..moveTo(0, -26 * scale)
      ..lineTo(8 * scale, -12 * scale)
      ..lineTo(9 * scale, 18 * scale)
      ..lineTo(-9 * scale, 18 * scale)
      ..lineTo(-8 * scale, -12 * scale)
      ..close();
    canvas.drawPath(bodyPath, bodyPaint);
    canvas.drawPath(bodyPath, border);

    // Sci-fi Glowing Core / Canopy
    final corePaint = Paint()..color = canopy..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(0, -4 * scale), 6 * scale, corePaint);
    canvas.drawCircle(Offset(0, -4 * scale), 3 * scale, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant PlanePainter oldDelegate) {
    return oldDelegate.level != level ||
        oldDelegate.isFlying != isFlying ||
        oldDelegate.flamePhase != flamePhase;
  }
}


// Lightweight flame painter for image-based flying planes
class FlameOnlyPainter extends CustomPainter {
  final double flamePhase;

  FlameOnlyPainter({this.flamePhase = 0.0});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final center = Offset(w / 2, h / 2);

    canvas.save();
    canvas.translate(center.dx, center.dy);

    final flicker = sin(flamePhase * pi);
    final flameLength = (h * 0.50) + (flicker * h * 0.22);
    final flameWidth = (w * 0.20) + (flicker * w * 0.05);
    final tailY = h * 0.22;

    // 1. Outer cyan glow vapor plume
    final plumePath = Path()
      ..moveTo(-flameWidth * 0.8, tailY)
      ..lineTo(flameWidth * 0.8, tailY)
      ..quadraticBezierTo(flameWidth * 0.9, tailY + flameLength * 0.6, 0, tailY + flameLength * 1.3)
      ..quadraticBezierTo(-flameWidth * 0.9, tailY + flameLength * 0.6, -flameWidth * 0.8, tailY)
      ..close();

    final plumePaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.cyanAccent.withValues(alpha: 0.85),
          Colors.lightBlueAccent.withValues(alpha: 0.45),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(-flameWidth, tailY, flameWidth * 2, flameLength * 1.4))
      ..style = PaintingStyle.fill;
    canvas.drawPath(plumePath, plumePaint);

    // 2. Middle fierce fire flame (Orange to Yellow/Cyan)
    final flamePath = Path()
      ..moveTo(-flameWidth * 0.5, tailY + 2)
      ..lineTo(flameWidth * 0.5, tailY + 2)
      ..quadraticBezierTo(flameWidth * 0.6, tailY + flameLength * 0.5, 0, tailY + flameLength)
      ..quadraticBezierTo(-flameWidth * 0.6, tailY + flameLength * 0.5, -flameWidth * 0.5, tailY + 2)
      ..close();

    final flamePaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.orangeAccent,
          Colors.amber,
          Colors.cyanAccent.withValues(alpha: 0.1),
        ],
      ).createShader(Rect.fromLTWH(-flameWidth * 0.6, tailY + 2, flameWidth * 1.2, flameLength))
      ..style = PaintingStyle.fill;
    canvas.drawPath(flamePath, flamePaint);

    // 3. Inner hot white core thrust
    final coreWidth = flameWidth * 0.25;
    final coreLength = flameLength * 0.45;
    final corePath = Path()
      ..moveTo(-coreWidth, tailY + 3)
      ..lineTo(coreWidth, tailY + 3)
      ..lineTo(0, tailY + 3 + coreLength)
      ..close();

    final corePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.95)
      ..style = PaintingStyle.fill;
    canvas.drawPath(corePath, corePaint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant FlameOnlyPainter oldDelegate) {
    return oldDelegate.flamePhase != flamePhase;
  }
}
