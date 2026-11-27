import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../game/config.dart';
import '../game/game_state.dart';
import '../services/sound_service.dart';
import 'plane_artwork.dart';

/// Modal dialog allowing the player to select a maneuver and a plane to perform it
class ManeuverSelectionDialog extends StatefulWidget {
  const ManeuverSelectionDialog({super.key});

  @override
  State<ManeuverSelectionDialog> createState() => _ManeuverSelectionDialogState();
}

class _ManeuverSelectionDialogState extends State<ManeuverSelectionDialog> {
  ManeuverConfig _selectedManeuver = kManeuverConfigs.first;
  int? _selectedSlotIndex;

  @override
  Widget build(BuildContext context) {
    final gs = context.watch<GameState>();

    // Eligible planes on apron with level >= _selectedManeuver.minLevel
    final eligibleSlots = <int>[];
    for (int i = 0; i < gs.slots.length; i++) {
      final s = gs.slots[i];
      if (!s.isEmpty && !s.isGiftBox && s.level >= _selectedManeuver.minLevel) {
        eligibleSlots.add(i);
      }
    }

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 420),
        decoration: BoxDecoration(
          color: const Color(0xFF111A29),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.6), width: 1.8),
          boxShadow: [
            BoxShadow(
              color: Colors.cyanAccent.withValues(alpha: 0.35),
              blurRadius: 20,
              spreadRadius: 2,
            ),
            const BoxShadow(
              color: Colors.black87,
              blurRadius: 30,
              offset: Offset(0, 10),
            ),
          ],
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF00E5FF), Color(0xFF7C4DFF)],
                      ),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.cyanAccent.withValues(alpha: 0.5),
                          blurRadius: 10,
                        ),
                      ],
                    ),
                    child: const Icon(Icons.airplanemode_active_rounded, color: Colors.white, size: 22),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'AEROBATIC MANEUVERS',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.1,
                          ),
                        ),
                        Text(
                          'Skywriting, gate timing & golden token prizes',
                          style: TextStyle(color: Colors.cyanAccent, fontSize: 10.5),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: Colors.white54, size: 22),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Step 1: Select Maneuver
              const Text(
                '1. CHOOSE MANEUVER',
                style: TextStyle(
                  color: Colors.amberAccent,
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 8),

              // Maneuver Cards
              ...kManeuverConfigs.map((cfg) {
                final isSelected = cfg.type == _selectedManeuver.type;
                final isUnlocked = gs.highestDiscoveredLevel >= cfg.minLevel;

                return GestureDetector(
                  onTap: () {
                    SoundService().hapticSelection();
                    setState(() {
                      _selectedManeuver = cfg;
                      _selectedSlotIndex = null; // Reset plane selection on maneuver change
                    });
                  },
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? Colors.cyan.shade900.withValues(alpha: 0.45)
                          : const Color(0xFF182438),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isSelected
                            ? Colors.cyanAccent
                            : (isUnlocked ? const Color(0xFF2E405E) : Colors.white12),
                        width: isSelected ? 1.8 : 1.0,
                      ),
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                color: Colors.cyanAccent.withValues(alpha: 0.3),
                                blurRadius: 8,
                              ),
                            ]
                          : null,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isSelected ? Colors.cyanAccent : const Color(0xFF22324D),
                          ),
                          child: Icon(
                            cfg.icon,
                            color: isSelected ? Colors.black : (isUnlocked ? Colors.cyanAccent : Colors.white30),
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    cfg.title,
                                    style: TextStyle(
                                      color: isUnlocked ? Colors.white : Colors.white38,
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  if (!isUnlocked)
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                      decoration: BoxDecoration(
                                        color: Colors.redAccent.withValues(alpha: 0.25),
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(color: Colors.redAccent, width: 0.8),
                                      ),
                                      child: Text(
                                        'Lv.${cfg.minLevel}',
                                        style: const TextStyle(color: Colors.redAccent, fontSize: 9, fontWeight: FontWeight.bold),
                                      ),
                                    )
                                  else if (cfg.type == ManeuverType.figure8 || cfg.type == ManeuverType.skyHeart)
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                      decoration: BoxDecoration(
                                        color: Colors.amber.withValues(alpha: 0.25),
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(color: Colors.amberAccent, width: 0.8),
                                      ),
                                      child: const Text(
                                        '+1 Token',
                                        style: TextStyle(color: Colors.amberAccent, fontSize: 8.5, fontWeight: FontWeight.w900),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                cfg.description,
                                style: const TextStyle(color: Colors.white60, fontSize: 10.5),
                              ),
                              const SizedBox(height: 3),
                              Row(
                                children: [
                                  Text(
                                    '${cfg.durationSeconds}s flight',
                                    style: const TextStyle(color: Colors.cyanAccent, fontSize: 10, fontWeight: FontWeight.bold),
                                  ),
                                  const Text(' • ', style: TextStyle(color: Colors.white38, fontSize: 10)),
                                  Text(
                                    '${cfg.rewardSeconds}s income reward',
                                    style: const TextStyle(color: Colors.greenAccent, fontSize: 10, fontWeight: FontWeight.bold),
                                  ),
                                  const Text(' • ', style: TextStyle(color: Colors.white38, fontSize: 10)),
                                  Text(
                                    '${cfg.cooldownSeconds}s cd',
                                    style: const TextStyle(color: Colors.orangeAccent, fontSize: 10, fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),

              const SizedBox(height: 12),

              // Step 2: Select Plane
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    '2. PICK APRON PLANE',
                    style: TextStyle(
                      color: Colors.amberAccent,
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.8,
                    ),
                  ),
                  Text(
                    'Req. Lv.${_selectedManeuver.minLevel}+',
                    style: const TextStyle(color: Colors.white54, fontSize: 10),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              if (eligibleSlots.isEmpty)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E2638),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Center(
                    child: Text(
                      'No plane on apron meets the Lv.${_selectedManeuver.minLevel} requirement yet. Merge planes to unlock!',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white60, fontSize: 11),
                    ),
                  ),
                )
              else
                SizedBox(
                  height: 90,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: eligibleSlots.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (context, i) {
                      final slotIdx = eligibleSlots[i];
                      final slot = gs.slots[slotIdx];
                      final isSelected = _selectedSlotIndex == slotIdx;
                      final isCooling = slot.hasManeuverCooldown;

                      return GestureDetector(
                        onTap: isCooling
                            ? () {
                                SoundService().hapticLight();
                              }
                            : () {
                                SoundService().hapticSelection();
                                setState(() {
                                  _selectedSlotIndex = slotIdx;
                                });
                              },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 72,
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? Colors.cyanAccent.withValues(alpha: 0.25)
                                : const Color(0xFF1C283C),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isSelected
                                  ? Colors.cyanAccent
                                  : (isCooling ? Colors.orangeAccent.withValues(alpha: 0.6) : Colors.white24),
                              width: isSelected ? 2.0 : 1.2,
                            ),
                            boxShadow: isSelected
                                ? [
                                    BoxShadow(
                                      color: Colors.cyanAccent.withValues(alpha: 0.35),
                                      blurRadius: 8,
                                    ),
                                  ]
                                : null,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Stack(
                                alignment: Alignment.center,
                                children: [
                                  SizedBox(
                                    width: 38,
                                    height: 38,
                                    child: PlaneArtwork(level: slot.level, size: 38),
                                  ),
                                  if (isCooling)
                                    Container(
                                      width: 38,
                                      height: 38,
                                      decoration: BoxDecoration(
                                        color: Colors.black87.withValues(alpha: 0.75),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Column(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          const Icon(Icons.timer_outlined, color: Colors.orangeAccent, size: 14),
                                          Text(
                                            '${slot.maneuverCooldownSeconds}s',
                                            style: const TextStyle(
                                              color: Colors.orangeAccent,
                                              fontSize: 8.5,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                decoration: BoxDecoration(
                                  color: Colors.purple.shade700,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  'Lv.${slot.level}',
                                  style: const TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),

              const SizedBox(height: 18),

              // Launch Button
              ElevatedButton(
                onPressed: (_selectedSlotIndex != null)
                    ? () {
                        SoundService().hapticHeavy();
                        final chosenSlotIdx = _selectedSlotIndex!;
                        final chosenPlaneLevel = gs.slots[chosenSlotIdx].level;
                        Navigator.pop(context);
                        final success = gs.launchManeuverOnTrack(
                          chosenPlaneLevel,
                          _selectedManeuver,
                          slotIndex: chosenSlotIdx,
                        );
                        if (!success) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Could not start maneuver. Ensure plane is ready!'),
                              backgroundColor: Colors.redAccent,
                            ),
                          );
                        }
                      }
                    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.cyanAccent,
                  foregroundColor: Colors.black,
                  disabledBackgroundColor: Colors.white12,
                  disabledForegroundColor: Colors.white38,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 6,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.flight_takeoff_rounded, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      _selectedSlotIndex != null ? 'START MANEUVER' : 'SELECT PLANE TO LAUNCH',
                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13, letterSpacing: 0.8),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Fullscreen Aerobatics Flight Track Screen
class AerobaticsScreen extends StatefulWidget {
  final ManeuverConfig maneuver;
  final int planeLevel;
  final int slotIndex;

  const AerobaticsScreen({
    super.key,
    required this.maneuver,
    required this.planeLevel,
    required this.slotIndex,
  });

  @override
  State<AerobaticsScreen> createState() => _AerobaticsScreenState();
}

enum _ManeuverPhase { ready, flying, results }

class _GateHit {
  final int index;
  final String label; // "PERFECT!" or "GOOD!"
  final Offset position;
  final Color color;
  _GateHit({required this.index, required this.label, required this.position, required this.color});
}

class _VaporPoint {
  final Offset pos;
  final double opacity;
  final Color color;
  _VaporPoint({required this.pos, required this.opacity, required this.color});
}

class _AerobaticsScreenState extends State<AerobaticsScreen> with TickerProviderStateMixin {
  late final AnimationController _flightCtrl;
  late final AnimationController _countdownCtrl;
  late final AnimationController _cloudCtrl;

  _ManeuverPhase _phase = _ManeuverPhase.ready;
  int _countdownNumber = 3;

  // Gate hit tracking (4 gates located along the path: at progress 0.20, 0.42, 0.65, 0.88)
  final List<double> _gatePositions = [0.20, 0.42, 0.65, 0.88];
  final Set<int> _hitGates = {};
  final List<_GateHit> _gatePops = [];
  final List<_VaporPoint> _skywritingTrail = [];

  // Star bursts & confetti particles
  final List<_Particle> _particles = [];

  @override
  void initState() {
    super.initState();

    _cloudCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 24),
    )..repeat();

    _countdownCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );

    _flightCtrl = AnimationController(
      vsync: this,
      duration: Duration(seconds: widget.maneuver.durationSeconds),
    );

    _flightCtrl.addListener(_onFlightTick);
    _flightCtrl.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _onFlightCompleted();
      }
    });

    _startReadySequence();
  }

  void _startReadySequence() {
    _countdownCtrl.forward(from: 0.0);
    _countdownCtrl.addListener(() {
      final val = _countdownCtrl.value;
      int num = 3 - (val * 3).floor();
      if (num < 1) num = 1;
      if (num != _countdownNumber) {
        setState(() {
          _countdownNumber = num;
        });
      }
    });

    Timer(const Duration(milliseconds: 2400), () {
      if (!mounted) return;
      setState(() {
        _phase = _ManeuverPhase.flying;
      });
      SoundService().hapticSelection();
      _flightCtrl.forward(from: 0.0);
    });
  }

  void _onFlightTick() {
    if (!mounted) return;
    final p = _flightCtrl.value;

    // Calculate current plane position
    final size = MediaQuery.of(context).size;
    final pos = _evaluateTrajectory(p, size);

    // Color gradient for skywriting trail (cyan -> gold -> magenta)
    final Color trailColor = HSVColor.fromAHSV(
      1.0,
      (p * 360.0) % 360.0,
      0.9,
      1.0,
    ).toColor();

    _skywritingTrail.add(_VaporPoint(pos: pos, opacity: 1.0, color: trailColor));

    // Update particles
    for (final part in _particles) {
      part.x += part.vx * 0.016;
      part.y += part.vy * 0.016;
      part.vy += 120.0 * 0.016; // gravity
      part.opacity = (part.opacity - 0.02).clamp(0.0, 1.0);
    }
    _particles.removeWhere((part) => part.opacity <= 0.0);

    setState(() {});
  }

  void _onFlightCompleted() {
    setState(() {
      _phase = _ManeuverPhase.results;
    });
    SoundService().playLevelUpSound();
    HapticFeedback.heavyImpact();

    // Spawn celebration confetti particles
    final rnd = Random();
    final size = MediaQuery.of(context).size;
    for (int i = 0; i < 60; i++) {
      _particles.add(_Particle(
        x: size.width / 2,
        y: size.height / 2,
        vx: (rnd.nextDouble() - 0.5) * 360,
        vy: -rnd.nextDouble() * 300 - 80,
        color: Colors.primaries[rnd.nextInt(Colors.primaries.length)],
        size: rnd.nextDouble() * 6 + 3,
        isStar: i % 3 == 0,
      ));
    }

    // Award game state rewards
    final gs = context.read<GameState>();
    final baseReward = getPlaneIncomePerSecond(widget.planeLevel) * widget.maneuver.rewardSeconds;
    final bonusMultiplier = 1.0 + (_hitGates.length * 0.20); // +20% per gate (up to +80%)
    final totalCoins = baseReward * bonusMultiplier;
    final bool getsToken = (_hitGates.length == 4) &&
        (widget.maneuver.type == ManeuverType.figure8 || widget.maneuver.type == ManeuverType.skyHeart);

    gs.completeManeuverReward(coins: totalCoins, getsGoldenToken: getsToken);
  }

  void _onScreenTapped() {
    if (_phase != _ManeuverPhase.flying) return;

    final currentP = _flightCtrl.value;
    final size = MediaQuery.of(context).size;

    // Check if near any unhit gate
    for (int i = 0; i < _gatePositions.length; i++) {
      if (_hitGates.contains(i)) continue;
      final gp = _gatePositions[i];
      final diff = (currentP - gp).abs();

      if (diff <= 0.065) {
        // Hit!
        _hitGates.add(i);
        final isPerfect = diff <= 0.028;
        final label = isPerfect ? 'PERFECT!' : 'GOOD!';
        final color = isPerfect ? Colors.amberAccent : Colors.cyanAccent;

        if (isPerfect) {
          HapticFeedback.heavyImpact();
        } else {
          HapticFeedback.lightImpact();
        }
        SoundService().playCoinSound();

        final gatePos = _evaluateTrajectory(gp, size);
        _gatePops.add(_GateHit(index: i, label: label, position: gatePos, color: color));

        // Burst particles at gate
        final rnd = Random();
        for (int p = 0; p < 18; p++) {
          final angle = rnd.nextDouble() * 2 * pi;
          final speed = rnd.nextDouble() * 140 + 40;
          _particles.add(_Particle(
            x: gatePos.dx,
            y: gatePos.dy,
            vx: cos(angle) * speed,
            vy: sin(angle) * speed,
            color: color,
            size: rnd.nextDouble() * 5 + 3,
            isStar: p % 2 == 0,
          ));
        }

        setState(() {});
        return;
      }
    }

    // Tap outside gate timing
    HapticFeedback.selectionClick();
  }

  Offset _evaluateTrajectory(double t, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final rx = size.width * 0.36;
    final ry = size.height * 0.28;

    switch (widget.maneuver.type) {
      case ManeuverType.loopTheLoop:
        // Dynamic vertical 360 loop with entry runway and climb
        final angle = t * 2 * pi - (pi / 2);
        final x = cx + rx * 0.8 * cos(angle);
        final y = cy + ry * 1.1 * sin(angle);
        return Offset(x, y);

      case ManeuverType.barrelRoll:
        // Corkscrew / helical trajectory across screen
        final x = (size.width * 0.12) + (size.width * 0.76 * t);
        final wave = sin(t * 4 * pi);
        final y = cy + wave * ry * 0.85;
        return Offset(x, y);

      case ManeuverType.figure8:
        // Lemniscate / Infinity curve
        final angle = t * 2 * pi;
        final scale = 2 / (3 - cos(2 * angle));
        final x = cx + rx * scale * cos(angle);
        final y = cy + ry * scale * sin(2 * angle) / 2;
        return Offset(x, y);

      case ManeuverType.skyHeart:
        // Cardioid heart curve
        final angle = t * 2 * pi;
        // Parametric heart formula
        final hx = 16 * pow(sin(angle), 3);
        final hy = -(13 * cos(angle) - 5 * cos(2 * angle) - 2 * cos(3 * angle) - cos(4 * angle));
        final x = cx + (hx / 18.0) * rx * 1.05;
        final y = (cy + 20) + (hy / 18.0) * ry * 0.95;
        return Offset(x, y);
    }
  }

  double _evaluateHeading(double t, Size size) {
    const delta = 0.005;
    final p1 = _evaluateTrajectory((t - delta).clamp(0.0, 1.0), size);
    final p2 = _evaluateTrajectory((t + delta).clamp(0.0, 1.0), size);
    return atan2(p2.dy - p1.dy, p2.dx - p1.dx);
  }

  double _evaluateRoll(double t) {
    if (widget.maneuver.type == ManeuverType.barrelRoll) {
      // 3 full 360 wing rolls
      return (t * 6 * pi);
    }
    return 0.0;
  }

  @override
  void dispose() {
    _flightCtrl.dispose();
    _countdownCtrl.dispose();
    _cloudCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final t = _flightCtrl.value;
    final currentPlanePos = _evaluateTrajectory(t, size);
    final heading = _evaluateHeading(t, size);
    final roll = _evaluateRoll(t);

    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _onScreenTapped,
        child: Stack(
          children: [
            // 1. Twilight / Night-to-Day gradient sky background
            AnimatedBuilder(
              animation: _flightCtrl,
              builder: (context, _) {
                final factor = _flightCtrl.value;
                return Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color.lerp(const Color(0xFF0A0F1D), const Color(0xFF0D2847), factor)!,
                        Color.lerp(const Color(0xFF1E2845), const Color(0xFF2C3E6B), factor)!,
                        Color.lerp(const Color(0xFF4A2545), const Color(0xFFD35400), factor)!,
                        Color.lerp(const Color(0xFF1C0D24), const Color(0xFFFFB300), factor)!,
                      ],
                    ),
                  ),
                );
              },
            ),

            // 2. Parallax Drifting Clouds
            AnimatedBuilder(
              animation: _cloudCtrl,
              builder: (context, _) {
                final shift = _cloudCtrl.value * size.width;
                return Stack(
                  children: [
                    Positioned(
                      top: 60,
                      left: -size.width + (shift * 0.4) % (size.width * 2),
                      child: Opacity(
                        opacity: 0.18,
                        child: Icon(Icons.cloud_rounded, color: Colors.white, size: size.width * 0.9),
                      ),
                    ),
                    Positioned(
                      top: 180,
                      left: -size.width + (shift * 0.8) % (size.width * 2),
                      child: Opacity(
                        opacity: 0.12,
                        child: Icon(Icons.cloud_rounded, color: Colors.white, size: size.width * 0.75),
                      ),
                    ),
                  ],
                );
              },
            ),

            // 3. Dashed Flight Path & Glowing Skywriting Trail
            CustomPaint(
              size: size,
              painter: _SkywritingPainter(
                maneuverType: widget.maneuver.type,
                trajectoryFunc: (val) => _evaluateTrajectory(val, size),
                skywritingTrail: _skywritingTrail,
                gatePositions: _gatePositions,
                hitGates: _hitGates,
              ),
            ),

            // 4. Custom Particles (Star bursts & Confetti)
            CustomPaint(
              size: size,
              painter: _ParticlePainter(particles: _particles),
            ),

            // 5. Gate Hit Text Popups ("PERFECT!" / "GOOD!")
            ..._gatePops.map((pop) {
              return Positioned(
                left: pop.position.dx - 60,
                top: pop.position.dy - 35,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.0, end: 1.0),
                  duration: const Duration(milliseconds: 600),
                  builder: (context, val, child) {
                    return Opacity(
                      opacity: (1.0 - val).clamp(0.0, 1.0),
                      child: Transform.translate(
                        offset: Offset(0, -val * 30),
                        child: Transform.scale(
                          scale: 1.0 + (val * 0.4),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: Colors.black87,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: pop.color, width: 1.5),
                              boxShadow: [
                                BoxShadow(
                                  color: pop.color.withValues(alpha: 0.6),
                                  blurRadius: 10,
                                ),
                              ],
                            ),
                            child: Text(
                              pop.label,
                              style: TextStyle(
                                color: pop.color,
                                fontWeight: FontWeight.w900,
                                fontSize: 13,
                                letterSpacing: 1.2,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              );
            }),

            // 6. Flying Plane with Wings Roll & Banking
            if (_phase == _ManeuverPhase.flying)
              Positioned(
                left: currentPlanePos.dx - 32,
                top: currentPlanePos.dy - 32,
                child: Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()
                    ..rotateZ(heading + (pi / 2))
                    ..rotateY(roll), // Wing flip during barrel roll
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Cyan/Gold Thrust Aura
                      Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.cyanAccent.withValues(alpha: 0.5),
                              blurRadius: 16,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                      ),
                      PlaneArtwork(level: widget.planeLevel, size: 52),
                    ],
                  ),
                ),
              ),

            // 7. Top HUD (Maneuver Title, Gate Hit Badges, Close Button)
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.5), width: 1.2),
                      ),
                      child: Row(
                        children: [
                          Icon(widget.maneuver.icon, color: Colors.cyanAccent, size: 18),
                          const SizedBox(width: 6),
                          Text(
                            widget.maneuver.title.toUpperCase(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Gate Hits Counter
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.amberAccent.withValues(alpha: 0.5), width: 1.2),
                      ),
                      child: Row(
                        children: List.generate(4, (i) {
                          final isHit = _hitGates.contains(i);
                          return Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: Icon(
                              isHit ? Icons.star_rounded : Icons.star_border_rounded,
                              color: isHit ? Colors.amberAccent : Colors.white30,
                              size: 18,
                            ),
                          );
                        }),
                      ),
                    ),

                    IconButton(
                      icon: const Icon(Icons.close_rounded, color: Colors.white70),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
            ),

            // 8. "Get Ready..." Countdown Overlay
            if (_phase == _ManeuverPhase.ready)
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'GET READY...',
                      style: TextStyle(
                        color: Colors.cyanAccent,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 2.0,
                        shadows: [
                          Shadow(color: Colors.cyanAccent, blurRadius: 16),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '$_countdownNumber',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 64,
                        fontWeight: FontWeight.w900,
                        shadows: [
                          Shadow(color: Colors.black87, blurRadius: 12, offset: Offset(0, 4)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.amberAccent, width: 1.2),
                      ),
                      child: const Text(
                        '👉 Tap anywhere when crossing gates for bonus coins!',
                        style: TextStyle(color: Colors.amberAccent, fontSize: 11.5, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),

            // 9. Results Overlay Card with Coin Count-up & Token Reward
            if (_phase == _ManeuverPhase.results)
              _buildResultsCard(context, size),
          ],
        ),
      ),
    );
  }

  Widget _buildResultsCard(BuildContext context, Size size) {
    final baseReward = getPlaneIncomePerSecond(widget.planeLevel) * widget.maneuver.rewardSeconds;
    final bonusMultiplier = 1.0 + (_hitGates.length * 0.20);
    final totalCoins = baseReward * bonusMultiplier;
    final bool getsToken = (_hitGates.length == 4) &&
        (widget.maneuver.type == ManeuverType.figure8 || widget.maneuver.type == ManeuverType.skyHeart);

    return Container(
      color: Colors.black87.withValues(alpha: 0.75),
      child: Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.5, end: 1.0),
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeOutBack,
          builder: (context, scale, child) {
            return Transform.scale(
              scale: scale,
              child: Container(
                width: min(size.width * 0.88, 360),
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: const Color(0xFF131D2E),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: Colors.amberAccent, width: 2.0),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.amberAccent.withValues(alpha: 0.4),
                      blurRadius: 24,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.emoji_events_rounded, color: Colors.amberAccent, size: 54),
                    const SizedBox(height: 8),
                    const Text(
                      'MANEUVER COMPLETE!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      widget.maneuver.title,
                      style: const TextStyle(color: Colors.cyanAccent, fontSize: 13, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),

                    // Stars for gates hit
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(4, (i) {
                        final isHit = _hitGates.contains(i);
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Icon(
                            isHit ? Icons.star_rounded : Icons.star_border_rounded,
                            color: isHit ? Colors.amberAccent : Colors.white24,
                            size: 32,
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_hitGates.length}/4 Gates Cleared (+${(_hitGates.length * 20)}% Bonus)',
                      style: const TextStyle(color: Colors.amberAccent, fontSize: 11, fontWeight: FontWeight.bold),
                    ),

                    const SizedBox(height: 16),

                    // Coin reward box
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1F2B40),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.amberAccent.withValues(alpha: 0.6), width: 1.2),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.monetization_on, color: Colors.amberAccent, size: 26),
                          const SizedBox(width: 8),
                          Text(
                            '+${formatNumber(totalCoins)} COINS',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Golden Token bonus banner if won
                    if (getsToken) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFFFB300), Color(0xFFFF6F00)],
                          ),
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.amber.withValues(alpha: 0.5),
                              blurRadius: 10,
                            ),
                          ],
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.stars_rounded, color: Colors.white, size: 18),
                            SizedBox(width: 6),
                            Text(
                              '+1 GOLDEN TOKEN EARNED!',
                              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 20),

                    // Claim / Continue button
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.amberAccent,
                        foregroundColor: Colors.black,
                        minimumSize: const Size(double.infinity, 44),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        elevation: 6,
                      ),
                      onPressed: () {
                        SoundService().hapticSuccess();
                        Navigator.pop(context);
                      },
                      child: const Text(
                        'CONTINUE',
                        style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14, letterSpacing: 0.8),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Particle {
  double x;
  double y;
  double vx;
  double vy;
  Color color;
  double size;
  double opacity = 1.0;
  final bool isStar;

  _Particle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.color,
    required this.size,
    this.isStar = false,
  });
}

class _SkywritingPainter extends CustomPainter {
  final ManeuverType maneuverType;
  final Offset Function(double progress) trajectoryFunc;
  final List<_VaporPoint> skywritingTrail;
  final List<double> gatePositions;
  final Set<int> hitGates;

  _SkywritingPainter({
    required this.maneuverType,
    required this.trajectoryFunc,
    required this.skywritingTrail,
    required this.gatePositions,
    required this.hitGates,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Draw dashed guideline path
    final dashPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    const sampleCount = 120;
    for (int i = 0; i < sampleCount; i += 2) {
      final t1 = i / sampleCount;
      final t2 = (i + 1) / sampleCount;
      final p1 = trajectoryFunc(t1);
      final p2 = trajectoryFunc(t2);
      canvas.drawLine(p1, p2, dashPaint);
    }

    // 2. Draw 4 glowing gates
    for (int i = 0; i < gatePositions.length; i++) {
      final gp = gatePositions[i];
      final pos = trajectoryFunc(gp);
      final isHit = hitGates.contains(i);

      // Gate glow
      final glowPaint = Paint()
        ..color = (isHit ? Colors.greenAccent : Colors.cyanAccent).withValues(alpha: isHit ? 0.6 : 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
      canvas.drawCircle(pos, 22, glowPaint);

      // Gate outer ring
      final ringPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..color = isHit ? Colors.greenAccent : Colors.cyanAccent;
      canvas.drawCircle(pos, 18, ringPaint);

      // Inner dot
      final dotPaint = Paint()
        ..style = PaintingStyle.fill
        ..color = isHit ? Colors.white : Colors.amberAccent;
      canvas.drawCircle(pos, 5, dotPaint);
    }

    // 3. Draw glowing skywriting line behind the plane
    if (skywritingTrail.length > 1) {
      for (int i = 1; i < skywritingTrail.length; i++) {
        final p1 = skywritingTrail[i - 1];
        final p2 = skywritingTrail[i];

        final linePaint = Paint()
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 5.0
          ..color = p2.color.withValues(alpha: 0.85);

        // Vapor blur outer pass
        final blurPaint = Paint()
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 10.0
          ..color = p2.color.withValues(alpha: 0.35)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);

        canvas.drawLine(p1.pos, p2.pos, blurPaint);
        canvas.drawLine(p1.pos, p2.pos, linePaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SkywritingPainter old) => true;
}

class _ParticlePainter extends CustomPainter {
  final List<_Particle> particles;

  _ParticlePainter({required this.particles});

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in particles) {
      final paint = Paint()
        ..color = p.color.withValues(alpha: p.opacity)
        ..style = PaintingStyle.fill;

      if (p.isStar) {
        _drawStar(canvas, Offset(p.x, p.y), p.size, paint);
      } else {
        canvas.drawCircle(Offset(p.x, p.y), p.size, paint);
      }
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
  bool shouldRepaint(covariant _ParticlePainter old) => true;
}
