import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../game/config.dart';
import '../game/game_state.dart';
import 'plane_artwork.dart';

class _Star {
  double x;
  double y;
  double size;
  double speed;
  double brightness;
  _Star({
    required this.x,
    required this.y,
    required this.size,
    required this.speed,
    required this.brightness,
  });
}

class _Meteor {
  double x; // normalized 0..1
  double y; // normalized 0..1
  double size; // width/height in px
  double speed; // vertical fall rate
  double angle;
  double rotationSpeed;
  Color glowColor;
  _Meteor({
    required this.x,
    required this.y,
    required this.size,
    required this.speed,
    required this.angle,
    required this.rotationSpeed,
    required this.glowColor,
  });
}

class _CosmicGem {
  double x;
  double y;
  double size;
  double speed;
  bool collected = false;
  Color color;
  _CosmicGem({
    required this.x,
    required this.y,
    required this.size,
    required this.speed,
    required this.color,
  });
}

class SpaceRaceScreen extends StatefulWidget {
  final int planeLevel;

  const SpaceRaceScreen({
    super.key,
    required this.planeLevel,
  });

  @override
  State<SpaceRaceScreen> createState() => _SpaceRaceScreenState();
}

class _SpaceRaceScreenState extends State<SpaceRaceScreen>
    with SingleTickerProviderStateMixin {
  final Random _rnd = Random();

  // Plane physics & one-finger sweeping control
  double _planeX = 0.5; // normalized 0.0..1.0
  double _targetPlaneX = 0.5;
  double _planeRoll = 0.0; // bank maneuver angle (-0.45..0.45 rad)

  // Game loop & state
  Timer? _gameTimer;
  DateTime _lastFrameTime = DateTime.now();
  bool _isGameOver = false;
  final bool _isPaused = false;
  double _gameTimeSeconds = 0;
  int _score = 0;
  int _gemsCollected = 0;
  double _distanceKm = 0;
  double _speedMultiplier = 1.0;

  // Background cosmos & entities
  final List<_Star> _stars = [];
  final List<_Meteor> _meteors = [];
  final List<_CosmicGem> _gems = [];

  // Spawn timers
  double _meteorSpawnCooldown = 0.0;
  double _gemSpawnCooldown = 0.0;

  @override
  void initState() {
    super.initState();
    _initCosmos();
    _startGame();
  }

  void _initCosmos() {
    _stars.clear();
    for (int i = 0; i < 70; i++) {
      _stars.add(_Star(
        x: _rnd.nextDouble(),
        y: _rnd.nextDouble(),
        size: _rnd.nextDouble() * 2.5 + 0.8,
        speed: _rnd.nextDouble() * 0.4 + 0.15,
        brightness: _rnd.nextDouble() * 0.7 + 0.3,
      ));
    }
  }

  void _startGame() {
    _isGameOver = false;
    _score = 0;
    _gemsCollected = 0;
    _distanceKm = 0;
    _gameTimeSeconds = 0;
    _speedMultiplier = 1.0;
    _meteors.clear();
    _gems.clear();
    _planeX = 0.5;
    _targetPlaneX = 0.5;
    _planeRoll = 0.0;
    _lastFrameTime = DateTime.now();

    _gameTimer?.cancel();
    _gameTimer = Timer.periodic(const Duration(milliseconds: 16), (_) => _tick());
  }

  @override
  void dispose() {
    _gameTimer?.cancel();
    super.dispose();
  }

  void _tick() {
    if (_isGameOver || _isPaused || !mounted) return;

    final now = DateTime.now();
    final dt = min(0.05, now.difference(_lastFrameTime).inMilliseconds / 1000.0);
    _lastFrameTime = now;

    setState(() {
      _gameTimeSeconds += dt;
      _distanceKm += (dt * 120 * _speedMultiplier);
      _speedMultiplier = 1.0 + min(1.8, _gameTimeSeconds * 0.035);

      // Smooth maneuver interpolation with banking effect
      final prevX = _planeX;
      _planeX += (_targetPlaneX - _planeX) * min(1.0, dt * 14.0);
      final deltaX = _planeX - prevX;
      // Tilt / roll into the turn
      final targetRoll = (deltaX * 18.0).clamp(-0.45, 0.45);
      _planeRoll += (targetRoll - _planeRoll) * min(1.0, dt * 10.0);

      // Starfield movement
      for (final s in _stars) {
        s.y += (s.speed * _speedMultiplier * dt * 0.7);
        if (s.y > 1.0) {
          s.y = 0.0;
          s.x = _rnd.nextDouble();
        }
      }

      // Spawning Meteors
      _meteorSpawnCooldown -= dt;
      final targetMeteorInterval = max(0.35, 1.15 - (_speedMultiplier * 0.28));
      if (_meteorSpawnCooldown <= 0) {
        _meteorSpawnCooldown = targetMeteorInterval;
        final size = _rnd.nextDouble() * 32.0 + 36.0;
        final glowColors = [
          Colors.orangeAccent,
          Colors.deepOrange,
          Colors.purpleAccent,
          Colors.redAccent,
          Colors.amberAccent,
        ];
        _meteors.add(_Meteor(
          x: _rnd.nextDouble() * 0.86 + 0.07,
          y: -0.15,
          size: size,
          speed: (0.45 + _rnd.nextDouble() * 0.35) * _speedMultiplier,
          angle: _rnd.nextDouble() * 2 * pi,
          rotationSpeed: (_rnd.nextDouble() - 0.5) * 4.0,
          glowColor: glowColors[_rnd.nextInt(glowColors.length)],
        ));
      }

      // Spawning Cosmic Energy Gems
      _gemSpawnCooldown -= dt;
      if (_gemSpawnCooldown <= 0) {
        _gemSpawnCooldown = 1.4 + _rnd.nextDouble() * 1.0;
        _gems.add(_CosmicGem(
          x: _rnd.nextDouble() * 0.84 + 0.08,
          y: -0.1,
          size: 28.0,
          speed: 0.38 * _speedMultiplier,
          color: _rnd.nextBool() ? Colors.cyanAccent : Colors.amberAccent,
        ));
      }

      // Update meteors & check collision
      final planeY = 0.82;
      final planeHitboxRadius = 0.045; // in normalized coords

      for (int i = _meteors.length - 1; i >= 0; i--) {
        final m = _meteors[i];
        m.y += m.speed * dt;
        m.angle += m.rotationSpeed * dt;

        // Collision detection with player plane
        final dx = (m.x - _planeX).abs();
        final dy = (m.y - planeY).abs();
        final hitRadius = (m.size / 700.0) + planeHitboxRadius;
        if (sqrt(dx * dx + dy * dy) < hitRadius) {
          _triggerGameOver();
          return;
        }

        if (m.y > 1.15) {
          _meteors.removeAt(i);
          _score += 10;
        }
      }

      // Update cosmic gems & check collection
      for (int i = _gems.length - 1; i >= 0; i--) {
        final g = _gems[i];
        g.y += g.speed * dt;

        final dx = (g.x - _planeX).abs();
        final dy = (g.y - planeY).abs();
        if (!g.collected && sqrt(dx * dx + dy * dy) < 0.065) {
          g.collected = true;
          _gemsCollected++;
          _score += 50;
        }

        if (g.y > 1.15 || g.collected) {
          _gems.removeAt(i);
        }
      }
    });
  }

  void _triggerGameOver() {
    _isGameOver = true;
    _gameTimer?.cancel();

    // Reward calculations based on score and high-tier plane multiplier
    final incomeRate = getPlaneIncomePerSecond(widget.planeLevel);
    final earnedCoins = incomeRate * (30 + (_score * 0.8));
    final earnedDiamonds = max(2.0, (_gemsCollected * 1.5).floorToDouble());

    final gs = context.read<GameState>();
    gs.addMiniGameReward(coins: earnedCoins, diamondsReward: earnedDiamonds);
  }

  @override
  Widget build(BuildContext context) {
    final highestName = getPlaneName(widget.planeLevel);

    return Scaffold(
      backgroundColor: const Color(0xFF060913),
      body: Stack(
        children: [
          // 1. Cosmic Deep Space Gradient Background
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFF03050C),
                    Color(0xFF0B1021),
                    Color(0xFF160F2E),
                    Color(0xFF0A0E1A),
                  ],
                ),
              ),
            ),
          ),

          // 2. Neon Nebulae / Ambient Glow Orbs
          Positioned(
            top: 80,
            left: -40,
            child: Container(
              width: 220,
              height: 220,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.purpleAccent.withValues(alpha: 0.12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.purple.withValues(alpha: 0.18),
                    blurRadius: 90,
                    spreadRadius: 40,
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            bottom: 120,
            right: -60,
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.cyanAccent.withValues(alpha: 0.10),
                boxShadow: [
                  BoxShadow(
                    color: Colors.cyan.withValues(alpha: 0.15),
                    blurRadius: 100,
                    spreadRadius: 50,
                  ),
                ],
              ),
            ),
          ),

          // 3. Animated Starfield & Meteors & Collectibles Custom Painter
          Positioned.fill(
            child: CustomPaint(
              painter: _SpacePainter(
                stars: _stars,
                meteors: _meteors,
                gems: _gems,
              ),
            ),
          ),

          // 4. One-Finger Interactive Gesture Layer
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanUpdate: (details) {
                final screenWidth = MediaQuery.of(context).size.width;
                setState(() {
                  final newTarget = _targetPlaneX + (details.delta.dx / screenWidth) * 1.35;
                  _targetPlaneX = newTarget.clamp(0.08, 0.92);
                });
              },
              onPanDown: (details) {
                final screenWidth = MediaQuery.of(context).size.width;
                setState(() {
                  _targetPlaneX = (details.localPosition.dx / screenWidth).clamp(0.08, 0.92);
                });
              },
            ),
          ),

          // 5. Player High-Tier Space Plane with Thruster Flames & Glow Maneuver
          Align(
            alignment: Alignment(
              (_planeX * 2.0) - 1.0,
              0.64,
            ),
            child: Transform.rotate(
              angle: _planeRoll,
              child: SizedBox(
                width: 90,
                height: 90,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Outer Hyperspace Engine Aura
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.cyanAccent.withValues(alpha: 0.45),
                            blurRadius: 28,
                            spreadRadius: 6,
                          ),
                          BoxShadow(
                            color: Colors.purpleAccent.withValues(alpha: 0.35),
                            blurRadius: 40,
                            spreadRadius: 10,
                          ),
                        ],
                      ),
                    ),
                    // High-Tier Plane Artwork
                    PlaneArtwork(
                      level: widget.planeLevel,
                      size: 78,
                      isFlying: true,
                    ),
                  ],
                ),
              ),
            ),
          ),

          // 6. Top Modern Glowing HUD Header
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Exit / Back Button
                      IconButton(
                        style: IconButton.styleFrom(
                          backgroundColor: const Color(0xFF131C2E).withValues(alpha: 0.8),
                          side: const BorderSide(color: Colors.white24),
                        ),
                        icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18),
                        onPressed: () => Navigator.of(context).pop(),
                      ),

                      // HUD Title Pill: Plane Level & Space Race
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0F172A).withValues(alpha: 0.9),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.cyanAccent, width: 1.5),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.cyanAccent.withValues(alpha: 0.25),
                              blurRadius: 12,
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.rocket_launch_rounded, color: Colors.cyanAccent, size: 18),
                            const SizedBox(width: 8),
                            Text(
                              'LV.${widget.planeLevel} $highestName',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Speed Multiplier Badge
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.amber.shade900.withValues(alpha: 0.4),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.amberAccent, width: 1.2),
                        ),
                        child: Text(
                          '${_speedMultiplier.toStringAsFixed(1)}X WARP',
                          style: const TextStyle(
                            color: Colors.amberAccent,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Score, Gems & Distance Bar
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF131C2E).withValues(alpha: 0.75),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildStatItem(
                          label: 'SCORE',
                          value: '$_score',
                          icon: Icons.stars_rounded,
                          color: Colors.orangeAccent,
                        ),
                        Container(width: 1, height: 26, color: Colors.white12),
                        _buildStatItem(
                          label: 'COSMIC GEMS',
                          value: '$_gemsCollected',
                          icon: Icons.diamond_rounded,
                          color: Colors.cyanAccent,
                        ),
                        Container(width: 1, height: 26, color: Colors.white12),
                        _buildStatItem(
                          label: 'DISTANCE',
                          value: '${_distanceKm.toStringAsFixed(0)} km',
                          icon: Icons.navigation_rounded,
                          color: Colors.purpleAccent,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 7. Touch Guidance Footer Pill
          if (!_isGameOver)
            Positioned(
              bottom: 24,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.3)),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.swipe_rounded, color: Colors.cyanAccent, size: 16),
                      SizedBox(width: 8),
                      Text(
                        'Swipe left & right to maneuver past meteors',
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // 8. Game Over / Victory Rewards Dialog Overlay
          if (_isGameOver)
            _buildGameOverOverlay(context, highestName),
        ],
      ),
    );
  }

  Widget _buildStatItem({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 14),
            const SizedBox(width: 4),
            Text(
              value,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 14,
                shadows: [
                  Shadow(color: color.withValues(alpha: 0.6), blurRadius: 8),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            color: color.withValues(alpha: 0.8),
            fontSize: 9,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
      ],
    );
  }

  Widget _buildGameOverOverlay(BuildContext context, String highestName) {
    final incomeRate = getPlaneIncomePerSecond(widget.planeLevel);
    final earnedCoins = incomeRate * (30 + (_score * 0.8));
    final earnedDiamonds = max(2.0, (_gemsCollected * 1.5).floorToDouble());

    return Container(
      color: Colors.black.withValues(alpha: 0.85),
      child: Center(
        child: Container(
          width: MediaQuery.of(context).size.width * 0.88,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: const Color(0xFF10192A),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: Colors.cyanAccent, width: 2),
            boxShadow: [
              BoxShadow(
                color: Colors.cyanAccent.withValues(alpha: 0.35),
                blurRadius: 35,
                spreadRadius: 6,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Cosmic Ribbon
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Colors.purpleAccent, Colors.cyanAccent],
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.workspace_premium_rounded, color: Colors.white, size: 22),
                    SizedBox(width: 8),
                    Text(
                      'RACE COMPLETE',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              Text(
                'Space Flight Alpha Ended',
                style: TextStyle(
                  color: Colors.cyanAccent.shade100,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Maneuvered: ${_distanceKm.toStringAsFixed(0)} km through asteroid fields',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white60, fontSize: 13),
              ),
              const SizedBox(height: 20),

              // Reward Cards
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1B263B),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.amber, width: 1.2),
                      ),
                      child: Column(
                        children: [
                          const Icon(Icons.monetization_on_rounded, color: Colors.amber, size: 26),
                          const SizedBox(height: 6),
                          Text(
                            '+${formatNumber(earnedCoins)}',
                            style: const TextStyle(
                              color: Colors.amber,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          const Text('Coins', style: TextStyle(color: Colors.white54, fontSize: 11)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1B263B),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.cyanAccent, width: 1.2),
                      ),
                      child: Column(
                        children: [
                          const Icon(Icons.diamond_rounded, color: Colors.cyanAccent, size: 26),
                          const SizedBox(height: 6),
                          Text(
                            '+${earnedDiamonds.toInt()}',
                            style: const TextStyle(
                              color: Colors.cyanAccent,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          const Text('Diamonds', style: TextStyle(color: Colors.white54, fontSize: 11)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Action Buttons
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF24334D),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: const BorderSide(color: Colors.white24),
                        ),
                      ),
                      icon: const Icon(Icons.exit_to_app_rounded, size: 18),
                      label: const Text('Back'),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.cyanAccent.shade700,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 10,
                        shadowColor: Colors.cyanAccent,
                      ),
                      icon: const Icon(Icons.replay_rounded, size: 18),
                      label: const Text('Play Again', style: TextStyle(fontWeight: FontWeight.bold)),
                      onPressed: () => _startGame(),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SpacePainter extends CustomPainter {
  final List<_Star> stars;
  final List<_Meteor> meteors;
  final List<_CosmicGem> gems;

  _SpacePainter({
    required this.stars,
    required this.meteors,
    required this.gems,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Draw starfield
    final starPaint = Paint()..style = PaintingStyle.fill;
    for (final s in stars) {
      starPaint.color = Colors.white.withValues(alpha: s.brightness);
      canvas.drawCircle(
        Offset(s.x * size.width, s.y * size.height),
        s.size,
        starPaint,
      );
    }

    // Draw meteors
    for (final m in meteors) {
      final center = Offset(m.x * size.width, m.y * size.height);
      final r = m.size / 2.0;

      // Burning tail / plasma trail
      final trailPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            m.glowColor.withValues(alpha: 0.65),
            Colors.transparent,
          ],
        ).createShader(Rect.fromLTWH(center.dx - (r * 0.7), center.dy - (r * 2.8), r * 1.4, r * 2.8));

      final trailPath = Path()
        ..moveTo(center.dx - (r * 0.7), center.dy)
        ..lineTo(center.dx + (r * 0.7), center.dy)
        ..lineTo(center.dx, center.dy - (r * 2.8))
        ..close();
      canvas.drawPath(trailPath, trailPaint);

      // Meteor body glow aura
      final glowPaint = Paint()
        ..color = m.glowColor.withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);
      canvas.drawCircle(center, r * 1.15, glowPaint);

      // Meteor rocky core
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(m.angle);

      final rockPaint = Paint()
        ..color = const Color(0xFF2C2224)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(Offset.zero, r, rockPaint);

      // Molten cracks
      final crackPaint = Paint()
        ..color = m.glowColor
        ..strokeWidth = 2.2
        ..style = PaintingStyle.stroke;
      canvas.drawLine(Offset(-r * 0.5, -r * 0.3), Offset(r * 0.3, r * 0.4), crackPaint);
      canvas.drawLine(Offset(-r * 0.2, r * 0.4), Offset(r * 0.5, -r * 0.2), crackPaint);

      canvas.restore();
    }

    // Draw cosmic energy gems
    for (final g in gems) {
      if (g.collected) continue;
      final center = Offset(g.x * size.width, g.y * size.height);
      final r = g.size / 2.0;

      // Glow halo
      final glowPaint = Paint()
        ..color = g.color.withValues(alpha: 0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
      canvas.drawCircle(center, r * 1.3, glowPaint);

      // Diamond polygon
      final diamondPaint = Paint()
        ..color = g.color
        ..style = PaintingStyle.fill;

      final path = Path()
        ..moveTo(center.dx, center.dy - r)
        ..lineTo(center.dx + r, center.dy)
        ..lineTo(center.dx, center.dy + r)
        ..lineTo(center.dx - r, center.dy)
        ..close();
      canvas.drawPath(path, diamondPaint);

      // Inner sparkle
      final corePaint = Paint()
        ..color = Colors.white
        ..style = PaintingStyle.fill;
      canvas.drawCircle(center, r * 0.35, corePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _SpacePainter oldDelegate) => true;
}
