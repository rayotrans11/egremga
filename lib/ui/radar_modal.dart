import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../game/game_state.dart';
import '../game/config.dart';
import '../services/sound_service.dart';

void showRadarScreen(BuildContext context) {
  SoundService().hapticMedium();
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => const _RadarModal(),
  );
}

class _RadarModal extends StatefulWidget {
  const _RadarModal();

  @override
  State<_RadarModal> createState() => _RadarModalState();
}

class _RadarModalState extends State<_RadarModal> with SingleTickerProviderStateMixin {
  late AnimationController _sweepController;

  @override
  void initState() {
    super.initState();
    _sweepController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
  }

  @override
  void dispose() {
    _sweepController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gs = context.watch<GameState>();
    final size = MediaQuery.of(context).size;
    final isWarning = gs.activeEmergency != null;

    return Container(
      height: size.height * 0.88,
      decoration: BoxDecoration(
        color: const Color(0xFF070F1E),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border.all(
          color: isWarning ? Colors.redAccent : Colors.cyanAccent.withValues(alpha: 0.6),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: (isWarning ? Colors.redAccent : Colors.cyanAccent).withValues(alpha: 0.25),
            blurRadius: 20,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Column(
        children: [
          // Drag handle
          Container(
            margin: const EdgeInsets.only(top: 10, bottom: 8),
            width: 44,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Header with military ATC title & close button
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: (isWarning ? Colors.redAccent : Colors.cyanAccent).withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isWarning ? Colors.redAccent : Colors.cyanAccent,
                      width: 1.5,
                    ),
                  ),
                  child: Icon(
                    Icons.radar_rounded,
                    color: isWarning ? Colors.redAccent : Colors.cyanAccent,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Text(
                            'AIR DEFENSE RADAR',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.2,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: isWarning ? Colors.red : Colors.green.shade800,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              isWarning ? 'ALERT' : 'ACTIVE',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'ATC INSTRUMENT PANEL • FREQ 124.85 MHz',
                        style: TextStyle(
                          color: Colors.cyanAccent.withValues(alpha: 0.7),
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded, color: Colors.white70),
                ),
              ],
            ),
          ),

          const Divider(color: Colors.white12, height: 12),

          // Warning / Alert banner if active
          if (isWarning) ...[
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.redAccent, width: 1.5),
              ),
              child: Row(
                children: [
                  const Icon(Icons.warning_amber_rounded, color: Colors.redAccent, size: 24),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'EMERGENCY: ${gs.activeEmergency!.title.toUpperCase()}',
                          style: const TextStyle(
                            color: Colors.redAccent,
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.5,
                          ),
                        ),
                        Text(
                          gs.activeEmergency!.message,
                          style: const TextStyle(color: Colors.white70, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Main radar scope and instrument gauges
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                children: [
                  // 1. Radar Scope Display
                  Center(
                    child: SizedBox(
                      width: 250,
                      height: 250,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          // Radar grid background & sweep animation
                          AnimatedBuilder(
                            animation: _sweepController,
                            builder: (context, _) {
                              return CustomPaint(
                                size: const Size(250, 250),
                                painter: _RadarScopePainter(
                                  sweepAngle: _sweepController.value * 2 * pi,
                                  isWarning: isWarning,
                                ),
                              );
                            },
                          ),

                          // Plane blips on radar
                          ...gs.trackPlanes.map((tp) {
                            final angle = tp.progress * 2 * pi - (pi / 2);
                            final radius = 80.0 + (tp.level % 3) * 15.0;
                            final x = 125.0 + radius * cos(angle);
                            final y = 125.0 + radius * sin(angle);

                            return Positioned(
                              left: x - 12,
                              top: y - 12,
                              child: _RadarPlaneBlip(plane: tp),
                            );
                          }),

                          // Center Tower Beacon
                          Container(
                            width: 14,
                            height: 14,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.cyanAccent,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.cyanAccent.withValues(alpha: 0.8),
                                  blurRadius: 8,
                                  spreadRadius: 2,
                                ),
                              ],
                            ),
                            child: const Center(
                              child: Icon(Icons.circle, color: Colors.white, size: 6),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // 2. Cockpit Flight Instruments (Speed, Altitude, Thrust, Heading)
                  _buildFlightInstruments(gs),

                  const SizedBox(height: 14),

                  // 3. Live Aircraft Telemetry Table
                  _buildTelemetryList(gs),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFlightInstruments(GameState gs) {
    final speed = (gs.speedMultiplier * 320).toInt();
    final planesCount = gs.trackPlanes.length;
    final incomeRate = gs.coinsPerSecond;
    final weather = gs.weatherInfo.name;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF0D1B2A),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.speed_rounded, color: Colors.cyanAccent, size: 16),
              const SizedBox(width: 6),
              Text(
                'PRIMARY FLIGHT INSTRUMENTS',
                style: TextStyle(
                  color: Colors.cyanAccent.withValues(alpha: 0.9),
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              // Airspeed Indicator
              Expanded(
                child: _buildInstrumentDial(
                  label: 'AIRSPEED',
                  value: '$speed',
                  unit: 'KTS',
                  icon: Icons.air_rounded,
                  color: gs.isAccelerating ? Colors.orangeAccent : Colors.cyanAccent,
                  isHighlight: gs.isAccelerating,
                ),
              ),
              const SizedBox(width: 8),
              // Fleet Count / Radar Targets
              Expanded(
                child: _buildInstrumentDial(
                  label: 'TARGETS',
                  value: '$planesCount',
                  unit: 'AIRBORNE',
                  icon: Icons.flight_takeoff_rounded,
                  color: Colors.greenAccent,
                  isHighlight: false,
                ),
              ),
              const SizedBox(width: 8),
              // Output Yield Rate
              Expanded(
                child: _buildInstrumentDial(
                  label: 'REVENUE',
                  value: formatNumber(incomeRate),
                  unit: 'G/SEC',
                  icon: Icons.monetization_on_rounded,
                  color: Colors.amberAccent,
                  isHighlight: false,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Condition & Warning Indicator strip
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFF08121E),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.white12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.wb_sunny_rounded, color: Colors.amberAccent, size: 14),
                    const SizedBox(width: 6),
                    Text(
                      'METAR: $weather',
                      style: const TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                Text(
                  gs.isAccelerating ? '⚡ REHEAT BOOST ENGAGED' : 'CRUISE ALTITUDE FL350',
                  style: TextStyle(
                    color: gs.isAccelerating ? Colors.orangeAccent : Colors.greenAccent,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInstrumentDial({
    required String label,
    required String value,
    required String unit,
    required IconData icon,
    required Color color,
    required bool isHighlight,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF08121E),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isHighlight ? color : color.withValues(alpha: 0.3),
          width: isHighlight ? 1.5 : 1,
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 12),
              const SizedBox(width: 3),
              Text(
                label,
                style: TextStyle(color: color.withValues(alpha: 0.8), fontSize: 9, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(color: color, fontSize: 16, fontWeight: FontWeight.w900),
          ),
          Text(
            unit,
            style: const TextStyle(color: Colors.white38, fontSize: 8, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildTelemetryList(GameState gs) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF0D1B2A),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.list_alt_rounded, color: Colors.cyanAccent, size: 16),
                  const SizedBox(width: 6),
                  Text(
                    'SQUAWK & TARGET IDENT',
                    style: TextStyle(
                      color: Colors.cyanAccent.withValues(alpha: 0.9),
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                    ),
                  ),
                ],
              ),
              Text(
                '${gs.trackPlanes.length} CONTACTS',
                style: const TextStyle(color: Colors.white38, fontSize: 10, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (gs.trackPlanes.isEmpty) ...[
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: Text(
                  'No aircraft currently airborne.\nDrag planes to the track or tap Accelerate!',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white38, fontSize: 12),
                ),
              ),
            ),
          ] else ...[
            ...gs.trackPlanes.map((tp) {
              final pct = (tp.progress * 100).toInt();
              final isManeuvering = tp.activeManeuver != null;

              return Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: isManeuvering ? Colors.deepPurple.withValues(alpha: 0.25) : const Color(0xFF08121E),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isManeuvering ? Colors.purpleAccent : Colors.cyanAccent.withValues(alpha: 0.2),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.cyanAccent.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        'LV.${tp.level}',
                        style: const TextStyle(color: Colors.cyanAccent, fontSize: 10, fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                'SQWK ${1200 + tp.level * 17}',
                                style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                              ),
                              if (isManeuvering) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                                  decoration: BoxDecoration(
                                    color: Colors.purpleAccent,
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                  child: Text(
                                    tp.activeManeuver!.title.toUpperCase(),
                                    style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.w900),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 2),
                          LinearProgressIndicator(
                            value: tp.progress,
                            backgroundColor: Colors.white10,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              isManeuvering ? Colors.purpleAccent : Colors.cyanAccent,
                            ),
                            minHeight: 3,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '$pct% LAP',
                      style: const TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}

class _RadarScopePainter extends CustomPainter {
  final double sweepAngle;
  final bool isWarning;

  _RadarScopePainter({required this.sweepAngle, required this.isWarning});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    final primaryColor = isWarning ? Colors.redAccent : Colors.cyanAccent;

    // Scope background
    final bgPaint = Paint()..color = const Color(0xFF030A14);
    canvas.drawCircle(center, radius, bgPaint);

    // Concentric range rings
    final ringPaint = Paint()
      ..color = primaryColor.withValues(alpha: 0.25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    for (int i = 1; i <= 4; i++) {
      canvas.drawCircle(center, radius * (i / 4.0), ringPaint);
    }

    // Crosshairs
    final linePaint = Paint()
      ..color = primaryColor.withValues(alpha: 0.3)
      ..strokeWidth = 1.0;

    canvas.drawLine(Offset(0, center.dy), Offset(size.width, center.dy), linePaint);
    canvas.drawLine(Offset(center.dx, 0), Offset(center.dx, size.height), linePaint);

    // Diagonal tick lines
    final diagPaint = Paint()
      ..color = primaryColor.withValues(alpha: 0.15)
      ..strokeWidth = 0.8;
    canvas.drawLine(const Offset(20, 20), Offset(size.width - 20, size.height - 20), diagPaint);
    canvas.drawLine(Offset(size.width - 20, 20), Offset(20, size.height - 20), diagPaint);

    // Rotating sweep gradient
    final sweepGradient = SweepGradient(
      center: Alignment.center,
      startAngle: sweepAngle - (pi / 3),
      endAngle: sweepAngle,
      colors: [
        primaryColor.withValues(alpha: 0.0),
        primaryColor.withValues(alpha: 0.35),
      ],
    );

    final sweepPaint = Paint()
      ..shader = sweepGradient.createShader(Rect.fromCircle(center: center, radius: radius))
      ..style = PaintingStyle.fill;

    canvas.drawCircle(center, radius, sweepPaint);

    // Outer border
    final borderPaint = Paint()
      ..color = primaryColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawCircle(center, radius, borderPaint);
  }

  @override
  bool shouldRepaint(covariant _RadarScopePainter oldDelegate) {
    return oldDelegate.sweepAngle != sweepAngle || oldDelegate.isWarning != isWarning;
  }
}

class _RadarPlaneBlip extends StatelessWidget {
  final TrackPlane plane;

  const _RadarPlaneBlip({required this.plane});

  @override
  Widget build(BuildContext context) {
    final isManeuver = plane.activeManeuver != null;
    final color = isManeuver ? Colors.purpleAccent : Colors.cyanAccent;

    return Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.3),
        border: Border.all(color: color, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.6),
            blurRadius: 6,
          ),
        ],
      ),
      child: Center(
        child: Text(
          '${plane.level}',
          style: TextStyle(
            color: Colors.white,
            fontSize: 9,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
