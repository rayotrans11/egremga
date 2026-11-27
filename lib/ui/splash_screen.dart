import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../game/game_state.dart';
import 'game_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _loadingCtrl;
  late final Animation<double> _loadingProgress;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    _loadingCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200), // Exactly 3.2 seconds loading
    );

    _loadingProgress = CurvedAnimation(
      parent: _loadingCtrl,
      curve: Curves.easeInOutCubic,
    );

    _loadingCtrl.addListener(() {
      setState(() {});
    });

    _loadingCtrl.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _checkAndNavigate();
      }
    });

    _loadingCtrl.forward();
  }

  void _checkAndNavigate() {
    if (_navigated || !mounted) return;
    final gs = context.read<GameState>();
    if (gs.isReady) {
      _navigated = true;
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 550),
          pageBuilder: (_, animation, secondaryAnimation) => const GameScreen(),
          transitionsBuilder: (_, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
        ),
      );
    } else {
      // If GameState is still loading from disk/init, wait a short beat
      Future.delayed(const Duration(milliseconds: 100), _checkAndNavigate);
    }
  }

  @override
  void dispose() {
    _loadingCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final progress = _loadingProgress.value;
    final percent = (progress * 100).toInt().clamp(0, 100);

    return Scaffold(
      backgroundColor: const Color(0xFF070B14),
      body: Stack(
        children: [
          // 1. Full-screen splash artwork
          Positioned.fill(
            child: Image.asset(
              'assets/splash/splash_bg.jpg',
              fit: BoxFit.cover,
              alignment: Alignment.center,
              errorBuilder: (_, __, ___) => Container(
                color: const Color(0xFF0B1220),
                child: const Center(
                  child: Icon(Icons.airplanemode_active_rounded, size: 80, color: Colors.cyanAccent),
                ),
              ),
            ),
          ),

          // 2. Subtle bottom gradient overlay for clear contrast on the loading bar
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 220,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.95),
                    Colors.black.withValues(alpha: 0.70),
                    Colors.black.withValues(alpha: 0.20),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),

          // 3. Bottom Loading Section: "Loading Resources...", Percentage, and Neon Blue Glowing Bar
          Positioned(
            left: 28,
            right: 28,
            bottom: 48,
            child: SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Text and percentage readout
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Color(0xFF00E5FF),
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'Loading Resources...',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                              shadows: [
                                Shadow(
                                  color: Color(0xFF00E5FF),
                                  blurRadius: 10,
                                ),
                                Shadow(
                                  color: Colors.black,
                                  blurRadius: 6,
                                  offset: Offset(0, 1),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      Text(
                        '$percent%',
                        style: const TextStyle(
                          color: Color(0xFF00E5FF),
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.0,
                          shadows: [
                            Shadow(
                              color: Color(0xFF00E5FF),
                              blurRadius: 12,
                            ),
                            Shadow(
                              color: Colors.black,
                              blurRadius: 6,
                              offset: Offset(0, 1),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),

                  // Neon Blue Glowing Progress Bar
                  _buildNeonProgressBar(progress),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNeonProgressBar(double progress) {
    return Container(
      height: 12,
      decoration: BoxDecoration(
        color: const Color(0xFF0D1C2E).withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: const Color(0xFF00E5FF).withValues(alpha: 0.4),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.6),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final maxW = constraints.maxWidth;
          final barW = (maxW * progress).clamp(0.0, maxW);

          return Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.centerLeft,
            children: [
              // Neon fill bar
              AnimatedContainer(
                duration: const Duration(milliseconds: 30),
                width: barW,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFF0091EA),
                      Color(0xFF00E5FF),
                      Color(0xFFE0F7FA),
                    ],
                    stops: [0.0, 0.75, 1.0],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF00E5FF).withValues(alpha: 0.8),
                      blurRadius: 14,
                      spreadRadius: 1.5,
                    ),
                    BoxShadow(
                      color: const Color(0xFF00B0FF).withValues(alpha: 0.5),
                      blurRadius: 22,
                      spreadRadius: 3,
                    ),
                  ],
                ),
              ),

              // Glowing head spark on the leading edge of the progress bar
              if (progress > 0.02)
                Positioned(
                  left: max(0.0, barW - 6),
                  child: Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.white.withValues(alpha: 0.9),
                          blurRadius: 8,
                          spreadRadius: 2,
                        ),
                        BoxShadow(
                          color: const Color(0xFF00E5FF).withValues(alpha: 0.8),
                          blurRadius: 14,
                          spreadRadius: 3,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
