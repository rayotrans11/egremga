import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../game/config.dart';
import '../game/game_state.dart';
import '../services/ad_service.dart';
import 'modals.dart';
import 'plane_artwork.dart';
import 'racetrack_widget.dart';
import 'slot_tile.dart';
import 'maneuver_screen.dart';
import 'merge_effects.dart';
import 'space_race_screen.dart';
import 'onboarding_dialog.dart';
import 'tutorial_overlay.dart';
import 'radar_modal.dart';
import '../services/progress_share_service.dart';
import '../services/sound_service.dart';

class _GlowNotice {
  final String id;
  final String message;
  final IconData icon;
  final Color color;
  _GlowNotice({required this.id, required this.message, required this.icon, required this.color});
}

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with WidgetsBindingObserver, TickerProviderStateMixin {
  bool _offlineDialogShown = false;
  int? _activeModalLevel;
  bool _onboardingShown = false;
  TutorialStep _tutorialStep = TutorialStep.done;
  final GlobalKey _screenshotKey = GlobalKey();

  AnimationController? _landingController;
  bool _isLanding = false;
  List<TrackPlane> _landingPlanes = [];

  _GlowNotice? _activeNotification;
  Timer? _notificationTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _landingController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 750),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final gs = context.read<GameState>();
    final ads = context.read<AdService>();
    gs.onMergeOrPlaneAdded = () {
      if (mounted) {
        ads.notifyMergeOrBuy(context: context);
      }
    };
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _landingController?.dispose();
    _notificationTimer?.cancel();
    super.dispose();
  }

  void _showGlowNotification({
    required String message,
    required IconData icon,
    required Color color,
    Duration duration = const Duration(milliseconds: 2600),
  }) {
    _notificationTimer?.cancel();
    setState(() {
      _activeNotification = _GlowNotice(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        message: message,
        icon: icon,
        color: color,
      );
    });
    _notificationTimer = Timer(duration, () {
      if (mounted) {
        setState(() {
          _activeNotification = null;
        });
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final gs = context.read<GameState>();
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      gs.save();
    } else if (state == AppLifecycleState.resumed) {
      gs.recalculateOfflineIncome();
    }
  }

  void _checkModals(GameState gs) {
    // Only display one popup at a time to prevent stacking
    if (_offlineDialogShown || _activeModalLevel != null) {
      return;
    }

    // Check First-Time Onboarding
    if (!gs.hasSeenOnboarding && !_onboardingShown) {
      _onboardingShown = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => OnboardingDialog(
            onStartTutorial: () {
              Navigator.pop(ctx);
              gs.completeOnboarding();
              setState(() {
                _tutorialStep = TutorialStep.welcome;
              });
            },
            onSkip: () {
              Navigator.pop(ctx);
              gs.completeOnboarding();
              gs.completeTutorial();
            },
          ),
        );
      });
      return;
    }

    // Check Offline earnings
    if (gs.offlineEarnings > 0) {
      _offlineDialogShown = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _showOfflineDialog(gs);
      });
      return;
    }

    // Check newly unlocked plane modal
    if (gs.newlyUnlockedLevel != null) {
      final lvl = gs.newlyUnlockedLevel!;
      _activeModalLevel = lvl;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => NewPlaneDialog(
            level: lvl,
            onClaim: () {
              Navigator.of(ctx).pop();
            },
          ),
        ).then((_) {
          _activeModalLevel = null;
          gs.dismissNewPlaneModal();
        });
      });
    }
  }

  void _showOfflineDialog(GameState gs) {
    final ads = context.read<AdService>();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF131B29),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: Colors.amber, width: 1.5)),
        title: const Row(
          children: [
            Icon(Icons.flight_takeoff_rounded, color: Colors.amber, size: 28),
            SizedBox(width: 8),
            Text('Welcome Back!', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ],
        ),
        content: Text(
          'Your airport earned ${formatNumber(gs.offlineEarnings)} coins while you were away!',
          style: const TextStyle(color: Colors.white70, fontSize: 16),
        ),
        actions: [
          TextButton(
            onPressed: () {
              gs.claimOfflineEarnings();
              Navigator.pop(ctx);
              _offlineDialogShown = false;
            },
            child: const Text('Claim', style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.amber.shade700,
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.ondemand_video_rounded),
            label: const Text('Claim 2X (Ad)', style: TextStyle(fontWeight: FontWeight.bold)),
            onPressed: () async {
              Navigator.pop(ctx);
              _offlineDialogShown = false;
              final ok = await ads.showRewardedAd(context, rewardDescription: 'Double your offline earnings!');
              gs.claimOfflineEarnings(multiplier: ok ? 2.0 : 1.0);
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final gs = context.watch<GameState>();
    if (!gs.isReady) {
      return const Scaffold(
        backgroundColor: Color(0xFF121B2A),
        body: Center(child: CircularProgressIndicator(color: Colors.cyanAccent)),
      );
    }

    _checkModals(gs);

    // Auto-advance interactive tutorial when player accomplishes the actions
    if (_tutorialStep == TutorialStep.mergePlanes && gs.totalMergesCount > 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _tutorialStep == TutorialStep.mergePlanes) {
          SoundService().hapticSuccess();
          setState(() {
            _tutorialStep = TutorialStep.launchTrack;
          });
          _showGlowNotification(
            message: 'Awesome merge! Now launch your plane to the racetrack!',
            icon: Icons.flag_rounded,
            color: Colors.greenAccent,
          );
        }
      });
    } else if (_tutorialStep == TutorialStep.launchTrack && gs.trackPlanes.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _tutorialStep == TutorialStep.launchTrack) {
          SoundService().hapticSuccess();
          setState(() {
            _tutorialStep = TutorialStep.speedBoost;
          });
          _showGlowNotification(
            message: 'Airborne! Tap Accelerate on the right for 2X boost!',
            icon: Icons.speed_rounded,
            color: Colors.orangeAccent,
          );
        }
      });
    } else if (_tutorialStep == TutorialStep.speedBoost && gs.isAccelerating) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _tutorialStep == TutorialStep.speedBoost) {
          SoundService().hapticSuccess();
          setState(() {
            _tutorialStep = TutorialStep.done;
          });
          gs.completeTutorial();
          _showGlowNotification(
            message: 'Tutorial completed! Enjoy your flight, Ace!',
            icon: Icons.military_tech_rounded,
            color: Colors.greenAccent,
          );
        }
      });
    }

    final currentSkin = gs.currentSkin;

    return Scaffold(
      backgroundColor: currentSkin.gradientColors.last,
      body: RepaintBoundary(
        key: _screenshotKey,
        child: Stack(
          children: [
            // Background airport tarmac gradient & optional world photography image
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: currentSkin.gradientColors,
                  ),
                ),
                child: currentSkin.imageUrl != null
                    ? Opacity(
                        opacity: 0.22,
                        child: Image.network(
                          currentSkin.imageUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                        ),
                      )
                    : null,
              ),
            ),

            SafeArea(
              child: Column(
                children: [
                // 1. Top HUD Header (Avatar, Player name, Currencies, Merge Quest)
                _buildTopHeader(gs),

                // 2. Middle Game Area: Oval Racetrack + Center Apron Grid + Side Action Buttons
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final w = constraints.maxWidth;
                      final h = constraints.maxHeight;

                      return Stack(
                        children: [
                          // Outer Racetrack Oval with animated flying planes
                          Positioned.fill(
                            child: RacetrackWidget(
                              planes: _isLanding ? const [] : gs.trackPlanes,
                            ),
                          ),

                          // Center Apron Slots Grid (3 columns x 4 rows)
                          Positioned(
                            top: 4,
                            bottom: 126,
                            left: 0,
                            right: 0,
                            child: Center(
                              child: SizedBox(
                                width: 254,
                                child: Stack(
                                  children: [
                                    GridView.builder(
                                      shrinkWrap: true,
                                      physics: const NeverScrollableScrollPhysics(),
                                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                                      itemCount: gs.slots.length,
                                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: 3,
                                        crossAxisSpacing: 4,
                                        mainAxisSpacing: 4,
                                        childAspectRatio: 0.90,
                                      ),
                                      itemBuilder: (ctx, i) => SlotTile(index: i),
                                    ),
                                    const Positioned.fill(
                                      child: MergeEffectsLayer(cols: 3, rows: 4),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),

                          // Bin Basket (shown on plane drag) + Emergency Landing Button + Glow Notification
                          // Positioned directly above Emergency Landing in the center control zone
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 48,
                            child: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  // Animated Bin Basket when dragging a plane, taking the former Maneuver spot
                                  _buildBinBasketTarget(context, gs),
                                  const SizedBox(height: 6),
                                  // Emergency Landing Button with danger triangle
                                  _buildEmergencyLandingButton(context, gs),
                                  const SizedBox(height: 6),
                                  // In-game glowing notification directly under Emergency Landing
                                  _buildGlowNotification(),
                                ],
                              ),
                            ),
                          ),

                          // Landing planes animation overlay
                          if (_isLanding && _landingController != null)
                            _buildLandingAnimationOverlay(w, h),

                          // Emergency ATC Alert Banner overlay (only appears when planes are racing)
                          if (gs.activeEmergency != null && gs.trackPlanes.isNotEmpty)
                            Positioned(
                              top: 12,
                              left: 60,
                              right: 60,
                              child: _buildEmergencyBanner(context, gs),
                            ),

                          // Interactive Guided Tutorial Overlay
                          if (_tutorialStep != TutorialStep.done)
                            TutorialOverlay(
                              step: _tutorialStep,
                              onNextStep: () {
                                SoundService().hapticSelection();
                                setState(() {
                                  if (_tutorialStep == TutorialStep.welcome) {
                                    _tutorialStep = TutorialStep.mergePlanes;
                                  } else if (_tutorialStep == TutorialStep.mergePlanes) {
                                    _tutorialStep = TutorialStep.launchTrack;
                                  } else if (_tutorialStep == TutorialStep.launchTrack) {
                                    _tutorialStep = TutorialStep.speedBoost;
                                  } else {
                                    _tutorialStep = TutorialStep.done;
                                    gs.completeTutorial();
                                    _showGlowNotification(
                                      message: 'Tutorial completed! Enjoy your flight, Ace!',
                                      icon: Icons.military_tech_rounded,
                                      color: Colors.greenAccent,
                                    );
                                  }
                                });
                              },
                              onSkip: () {
                                SoundService().hapticLight();
                                setState(() {
                                  _tutorialStep = TutorialStep.done;
                                });
                                gs.completeTutorial();
                              },
                            ),

                          // Side Action Buttons (Left Column)
                          Positioned(
                            left: 8,
                            top: 10,
                            bottom: 10,
                            child: _buildLeftSideButtons(context, gs),
                          ),

                          // Side Action Buttons (Right Column)
                          Positioned(
                            right: 8,
                            top: 10,
                            bottom: 10,
                            child: _buildRightSideButtons(context, gs),
                          ),
                        ],
                      );
                    },
                  ),
                ),

                // 3. Bottom Control Bar: Invite, Big Buy Button, Collection Book
                _buildBottomBar(context, gs),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}


  void _showAutoMergeConfirmDialog(BuildContext context, GameState gs) {
    SoundService().hapticSelection();
    final isFree = !gs.hasUsedFreeAutoMerge;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF16253B),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: Colors.cyanAccent, width: 1.5)),
        title: Row(
          children: [
            const Icon(Icons.smart_toy_rounded, color: Colors.cyanAccent, size: 28),
            const SizedBox(width: 10),
            const Text('Auto-Merge Drone', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
            const Spacer(),
            if (isFree)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.green,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text('FREE', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
              ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Deploy the automated drone assistant to automatically merge matching planes on your apron for 2 Minutes (120 seconds)!', style: TextStyle(color: Colors.white70, fontSize: 14)),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(isFree ? Icons.card_giftcard_rounded : Icons.ondemand_video_rounded, color: isFree ? Colors.greenAccent : Colors.amberAccent, size: 18),
                const SizedBox(width: 6),
                Text(
                  isFree ? '1st Activation is 100% FREE! (No ad required)' : 'Watch a short video ad to activate',
                  style: TextStyle(color: isFree ? Colors.greenAccent : Colors.amberAccent, fontSize: 12, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: isFree ? Colors.green : Colors.blueAccent,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            icon: Icon(isFree ? Icons.check_circle_rounded : Icons.play_arrow_rounded),
            label: Text(isFree ? 'Claim FREE' : 'Claim (Watch Ad)', style: const TextStyle(fontWeight: FontWeight.bold)),
            onPressed: () async {
              Navigator.pop(ctx);
              if (isFree) {
                gs.hasUsedFreeAutoMerge = true;
                gs.activateAutoMerge(seconds: 120);
                gs.save();
                _showGlowNotification(
                  message: 'Free Auto-Merge Active (120s)!',
                  icon: Icons.smart_toy_rounded,
                  color: Colors.greenAccent,
                );
              } else {
                final ads = context.read<AdService>();
                final ok = await ads.showRewardedAd(context, rewardDescription: 'Activate Auto-Merge Drone for 2 Minutes!');
                if (ok) {
                  gs.activateAutoMerge(seconds: 120);
                  _showGlowNotification(
                    message: 'Auto-Merge Active (120s)',
                    icon: Icons.smart_toy_rounded,
                    color: Colors.cyanAccent,
                  );
                }
              }
            },
          ),
        ],
      ),
    );
  }

  void _showAccelerateConfirmDialog(BuildContext context, GameState gs) {
    SoundService().hapticSelection();
    final isFree = !gs.hasUsedFreeAccelerate;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF16253B),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: Colors.orangeAccent, width: 1.5)),
        title: Row(
          children: [
            const Icon(Icons.speed_rounded, color: Colors.orangeAccent, size: 28),
            const SizedBox(width: 10),
            const Text('Turbo Speed Boost', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
            const Spacer(),
            if (isFree)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.green,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text('FREE', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
              ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Supercharge your airport racetrack with 2X flight speeds and double coin yields for 2 Minutes (120 seconds)!', style: TextStyle(color: Colors.white70, fontSize: 14)),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(isFree ? Icons.card_giftcard_rounded : Icons.ondemand_video_rounded, color: isFree ? Colors.greenAccent : Colors.amberAccent, size: 18),
                const SizedBox(width: 6),
                Text(
                  isFree ? '1st Activation is 100% FREE! (No ad required)' : 'Watch a short video ad to activate',
                  style: TextStyle(color: isFree ? Colors.greenAccent : Colors.amberAccent, fontSize: 12, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: isFree ? Colors.green : Colors.orange.shade800,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            icon: Icon(isFree ? Icons.check_circle_rounded : Icons.play_arrow_rounded),
            label: Text(isFree ? 'Claim FREE' : 'Claim (Watch Ad)', style: const TextStyle(fontWeight: FontWeight.bold)),
            onPressed: () async {
              Navigator.pop(ctx);
              if (isFree) {
                gs.hasUsedFreeAccelerate = true;
                gs.activateAccelerate(seconds: 120);
                gs.save();
                _showGlowNotification(
                  message: 'Free 2X Speed Boost Active (120s)!',
                  icon: Icons.speed_rounded,
                  color: Colors.greenAccent,
                );
              } else {
                final ads = context.read<AdService>();
                final ok = await ads.showRewardedAd(context, rewardDescription: '2X Track Speed & Double Income for 2 Minutes!');
                if (ok) {
                  gs.activateAccelerate(seconds: 120);
                  _showGlowNotification(
                    message: '2X Track Speed (120s)',
                    icon: Icons.speed_rounded,
                    color: Colors.orangeAccent,
                  );
                }
              }
            },
          ),
        ],
      ),
    );
  }

  // --- Top Header ---
  Widget _buildTopHeader(GameState gs) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      child: Column(
        children: [
          // Row 1: Top Currency Pills (Plane Currency & Blue Diamonds)
          Row(
            children: [
              // Plane Virtual Currency Pill
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0D251D),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.greenAccent.shade400, width: 1.2),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.flight_rounded, color: Colors.greenAccent, size: 18),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          gs.greenCash.toStringAsFixed(2),
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.all(2),
                        decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.greenAccent),
                        child: const Icon(Icons.add, size: 12, color: Colors.black),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),

              // Blue Diamond Pill
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0C243B),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.lightBlueAccent, width: 1.2),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.diamond_rounded, color: Colors.lightBlueAccent, size: 18),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          gs.diamonds.toStringAsFixed(2),
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.all(2),
                        decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.lightBlueAccent),
                        child: const Icon(Icons.add, size: 12, color: Colors.black),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 6),

              // Golden Token Pill
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF2C1D06), Color(0xFF3E2808)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.amberAccent, width: 1.2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.amber.withValues(alpha: 0.25),
                      blurRadius: 4,
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.stars_rounded, color: Colors.amberAccent, size: 18),
                    const SizedBox(width: 4),
                    Text(
                      '${gs.goldenTokens}',
                      style: const TextStyle(color: Colors.amberAccent, fontWeight: FontWeight.w900, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),

          // Row 2: Big Golden Coins Balance + Income/sec Rate + Top Merge Quest Banner
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Coins display & per second
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.amber,
                    ),
                    child: const Icon(Icons.monetization_on, color: Colors.brown, size: 24),
                  ),
                  const SizedBox(width: 6),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        formatNumber(gs.goldCoins),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          shadows: [Shadow(color: Colors.black54, blurRadius: 4, offset: Offset(1, 1))],
                        ),
                      ),
                      Text(
                        '+${formatNumber(gs.coinsPerSecond)}/s',
                        style: TextStyle(
                          color: gs.isAccelerating ? Colors.orangeAccent : Colors.greenAccent,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              // Weather Status Pill (Creative Airport Condition)
              GestureDetector(
                onTap: () => showActionDialog(
                  context,
                  title: gs.weatherInfo.name,
                  description: '${gs.weatherInfo.description}\n\nWeather conditions dynamically change airport cruising speeds and yields.',
                  icon: _getWeatherIcon(gs.currentWeather),
                  color: Colors.cyanAccent,
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF16253B),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.5), width: 1),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(_getWeatherIcon(gs.currentWeather), color: Colors.cyanAccent, size: 16),
                      const SizedBox(width: 4),
                      Text(
                        gs.weatherInfo.name.split(' ').first,
                        style: const TextStyle(color: Colors.cyanAccent, fontSize: 11, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ),

              // Merge Plane Quest Banner (0/30)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFFB300), Color(0xFFFFA000)],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white, width: 1.5),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 4, offset: const Offset(0, 2)),
                  ],
                ),
                child: Row(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Merge Plane',
                          style: TextStyle(color: Color(0xFF3E2723), fontWeight: FontWeight.bold, fontSize: 11),
                        ),
                        Text(
                          '${gs.mergeCounter}/${gs.mergeGoal}',
                          style: const TextStyle(color: Color(0xFF3E2723), fontWeight: FontWeight.w900, fontSize: 13),
                        ),
                      ],
                    ),
                    const SizedBox(width: 6),
                    const Icon(Icons.diamond_rounded, color: Colors.cyanAccent, size: 20),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // --- Left Side Floating Icons ---
  Widget _buildLeftSideButtons(BuildContext context, GameState gs) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // Top section: Route
        _buildSideIconButton(
          icon: Icons.public_rounded,
          badge: gs.activeFlights.isNotEmpty ? '${gs.activeFlights.length}' : '100',
          badgeColor: gs.activeFlights.any((f) => f.isCompleted) ? Colors.greenAccent : Colors.blueAccent,
          label: 'Route',
          color: Colors.blueAccent,
          onTap: () => showRoutesSheet(context),
        ),

        // Middle clearance spacer so START text and drop zone (around top: 38% - 50%) stay unobstructed
        const Spacer(),

        // Radar Button balancing Space Race on the right (shows ATC instruments & telemetry)
        _buildSideIconButton(
          icon: Icons.radar_rounded,
          badge: gs.activeEmergency != null ? 'ALERT' : (gs.trackPlanes.isNotEmpty ? '${gs.trackPlanes.length}' : null),
          badgeColor: gs.activeEmergency != null ? Colors.redAccent : Colors.cyanAccent,
          label: 'Radar',
          color: gs.activeEmergency != null ? Colors.redAccent : Colors.cyanAccent,
          onTap: () => showRadarScreen(context),
        ),

        const SizedBox(height: 14),

        // Maneuver button kept in same place (aligned with Auto-Merge button)
        _buildManeuverButton(context, gs),

        const SizedBox(height: 14),

        // Skin button under Maneuver button on the exact same level as Accelerate button
        _buildSideIconButton(
          icon: Icons.storefront_rounded,
          badge: 'NEW',
          badgeColor: Colors.amber.shade800,
          label: 'Skin',
          color: Colors.amber.shade700,
          onTap: () => showAirportSkinsSheet(context),
        ),
      ],
    );
  }

  // --- Right Side Floating Icons ---
  Widget _buildRightSideButtons(BuildContext context, GameState gs) {
    final ads = context.read<AdService>();

    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // Top section: Club
        _buildSideIconButton(
          icon: Icons.home_work_rounded,
          badge: gs.canClaimClubReward ? 'FREE' : null,
          badgeColor: Colors.green,
          label: 'Club',
          color: Colors.redAccent,
          onTap: () => showAirlineClubSheet(context),
        ),

        // Middle clearance spacer so FINISH line text (around top: 46%) stays clear
        const Spacer(),


        // Mini Space Race Plane Game Button (Unlocked at Plane Level 10)
        Builder(
          builder: (context) {
            final isUnlocked = gs.highestDiscoveredLevel >= 10;
            return GestureDetector(
              onTap: () {
                context.read<AdService>().notifyActionClick(context: context);
                if (isUnlocked) {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => SpaceRaceScreen(planeLevel: gs.highestDiscoveredLevel),
                    ),
                  );
                } else {
                  _showGlowNotification(
                    message: 'Reach plane level 10 to unlock Space Race! (Highest: LV.${gs.highestDiscoveredLevel})',
                    icon: Icons.lock_outline_rounded,
                    color: Colors.amberAccent,
                  );
                }
              },
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: isUnlocked
                          ? const LinearGradient(
                              colors: [Color(0xFF8A2387), Color(0xFFE94057), Color(0xFFF27121)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            )
                          : null,
                      color: isUnlocked ? null : const Color(0xFF1B2A3D).withValues(alpha: 0.6),
                      border: Border.all(
                        color: isUnlocked ? Colors.cyanAccent : Colors.white24,
                        width: isUnlocked ? 2 : 1.2,
                      ),
                      boxShadow: isUnlocked
                          ? [
                              BoxShadow(
                                color: Colors.cyanAccent.withValues(alpha: 0.5),
                                blurRadius: 10,
                                spreadRadius: 1.5,
                              ),
                              BoxShadow(
                                color: Colors.purpleAccent.withValues(alpha: 0.4),
                                blurRadius: 14,
                                spreadRadius: 2,
                              ),
                            ]
                          : [],
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Icon(
                          isUnlocked ? Icons.rocket_launch_rounded : Icons.rocket_outlined,
                          color: isUnlocked ? Colors.white : Colors.white38,
                          size: 24,
                        ),
                        if (!isUnlocked)
                          Positioned(
                            bottom: 2,
                            right: 2,
                            child: Container(
                              padding: const EdgeInsets.all(2),
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Color(0xFF0F172A),
                              ),
                              child: const Icon(Icons.lock, color: Colors.amberAccent, size: 10),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    isUnlocked ? 'Race' : 'LV.10',
                    style: TextStyle(
                      color: isUnlocked ? Colors.cyanAccent : Colors.white38,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      shadows: isUnlocked
                          ? [
                              Shadow(color: Colors.cyanAccent.withValues(alpha: 0.8), blurRadius: 6),
                            ]
                          : null,
                    ),
                  ),
                ],
              ),
            );
          },
        ),

        const SizedBox(height: 14),

        // Lowered Auto Merge Button well below the FINISH line
        GestureDetector(
          onTap: () {
            if (gs.isAutoMerging) {
              gs.stopAutoMerge();
              _showGlowNotification(
                message: 'Auto-Merge Paused',
                icon: Icons.pause_circle_rounded,
                color: Colors.cyanAccent,
              );
            } else {
              _showAutoMergeConfirmDialog(context, gs);
            }
          },
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: gs.isAutoMerging ? Colors.blueAccent : const Color(0xFF1B2A3D),
                  border: Border.all(color: Colors.blueAccent, width: 2),
                ),
                child: Icon(
                  gs.isAutoMerging ? Icons.pause_rounded : Icons.smart_toy_rounded,
                  color: Colors.cyanAccent,
                  size: 26,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                gs.isAutoMerging ? '${gs.autoMergeSecondsLeft}s' : 'Auto',
                style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        // Accelerate (Speed Up) Button at bottom - 2nd tap stops speed boost
        GestureDetector(
          onTap: () {
            if (gs.isAccelerating) {
              gs.stopAccelerate();
              _showGlowNotification(
                message: 'Speed Boost Stopped',
                icon: Icons.pause_circle_rounded,
                color: Colors.orangeAccent,
              );
            } else {
              _showAccelerateConfirmDialog(context, gs);
            }
          },
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: gs.isAccelerating ? Colors.orangeAccent : const Color(0xFF1B2A3D),
                  border: Border.all(color: Colors.orangeAccent, width: 2),
                ),
                child: Icon(
                  gs.isAccelerating ? Icons.pause_rounded : Icons.speed_rounded,
                  color: gs.isAccelerating ? Colors.black87 : Colors.orangeAccent,
                  size: 26,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                gs.isAccelerating ? '${gs.accelerateSecondsLeft}s' : 'Accelerate',
                style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSideIconButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
    String? badge,
    Color? badgeColor,
  }) {
    return GestureDetector(
      onTap: () {
        context.read<AdService>().notifyActionClick(context: context);
        onTap();
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: const Color(0xFF1E2838),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: color.withOpacity(0.8), width: 1.5),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 4, offset: const Offset(0, 2)),
                  ],
                ),
                child: Icon(icon, color: color, size: 24),
              ),
              if (badge != null)
                Positioned(
                  top: -6,
                  right: -6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                    decoration: BoxDecoration(
                      color: badgeColor ?? Colors.red,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.white, width: 1),
                    ),
                    child: Text(
                      badge,
                      style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 9, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  // --- Bottom Control Bar ---
  Widget _buildBottomBar(BuildContext context, GameState gs) {
    final buyLvl = gs.currentBuyPlaneLevel;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF0F1826),
        border: Border(top: BorderSide(color: Colors.white.withOpacity(0.1))),
      ),
      child: Row(
        children: [
          // Left: Share Game Progress Button
          GestureDetector(
            onTap: () {
              ProgressShareService.shareGameProgress(
                context: context,
                repaintBoundaryKey: _screenshotKey,
                gs: gs,
              );
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF29B6F6), Color(0xFF0288D1)]),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withValues(alpha: 0.8), width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: Colors.lightBlueAccent.withValues(alpha: 0.35),
                    blurRadius: 6,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: const Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.share_rounded, color: Colors.white, size: 24),
                  Text('Share', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),

          // Center: Large Yellow Buy Button (with Plane preview & cost)
          Expanded(
            child: GestureDetector(
              onTap: gs.canBuyPlane
                  ? () {
                      SoundService().hapticLight();
                      gs.buyPlane();
                    }
                  : null,
              child: Container(
                height: 56,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: gs.canBuyPlane
                        ? [const Color(0xFFFFB300), const Color(0xFFFF8F00)]
                        : [Colors.grey.shade700, Colors.grey.shade800],
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: gs.canBuyPlane ? Colors.yellowAccent : Colors.white24,
                    width: 2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: gs.canBuyPlane ? Colors.amber.withOpacity(0.5) : Colors.black26,
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Preview plane thumbnail
                    SizedBox(
                      width: 40,
                      height: 40,
                      child: PlaneArtwork(level: buyLvl, size: 40),
                    ),
                    const SizedBox(width: 8),
                    // Coin icon + Price
                    const Icon(Icons.monetization_on, color: Color(0xFF4E342E), size: 20),
                    const SizedBox(width: 4),
                    Text(
                      gs.emptySlotCount > 0 ? formatNumber(gs.buyPlaneCost) : 'FULL',
                      style: const TextStyle(
                        color: Color(0xFF3E2723),
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Level badge on the buy button
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.greenAccent.shade700,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '$buyLvl',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),

          // Right: Collection Book (12 / 60)
          GestureDetector(
            onTap: () {
              context.read<AdService>().notifyActionClick(context: context);
              showCollectionSheet(context);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF66BB6A), Color(0xFF43A047)]),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withOpacity(0.8), width: 1.5),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.menu_book_rounded, color: Colors.white, size: 22),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                    decoration: BoxDecoration(
                      color: Colors.redAccent.shade700,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '${gs.highestDiscoveredLevel}/60',
                      style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const Text('Collection', style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  IconData _getWeatherIcon(AirportWeather weather) {
    switch (weather) {
      case AirportWeather.tailwind:
        return Icons.air_rounded;
      case AirportWeather.stormy:
        return Icons.thunderstorm_rounded;
      case AirportWeather.foggy:
        return Icons.cloudy_snowing;
      case AirportWeather.clear:
      default:
        return Icons.wb_sunny_rounded;
    }
  }

  Widget _buildEmergencyBanner(BuildContext context, GameState gs) {
    final em = gs.activeEmergency!;
    return Material(
      color: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFFD32F2F),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.amberAccent, width: 2),
          boxShadow: [
            BoxShadow(
              color: Colors.red.withValues(alpha: 0.6),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: Colors.amberAccent, size: 28),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    em.title,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11),
                  ),
                  Text(
                    '+${formatNumber(em.rewardCoins)} coins  +15 💎',
                    style: const TextStyle(color: Colors.amberAccent, fontSize: 10, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
            ElevatedButton(
              onPressed: () {
                final success = gs.resolveEmergency();
                if (!success) {
                  _showGlowNotification(
                    message: 'Parking full! Merge planes to land',
                    icon: Icons.warning_rounded,
                    color: Colors.redAccent,
                  );
                } else {
                  _showGlowNotification(
                    message: 'Emergency flight landed (LV.${em.planeLevel})!',
                    icon: Icons.flight_land_rounded,
                    color: Colors.greenAccent,
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.amber,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                minimumSize: const Size(50, 28),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text('LAND!', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 11)),
            ),
          ],
        ),
      ),
    );
  }

  void _showEmergencyLandingConfirmDialog(BuildContext context, GameState gs) {
    SoundService().hapticHeavy();

    final activeRoutesCount = gs.activeFlights.length;
    final trackPlanesCount = gs.trackPlanes.length;

    if (activeRoutesCount == 0 && trackPlanesCount == 0) {
      _showGlowNotification(
        message: 'No planes airborne to land',
        icon: Icons.warning_amber_rounded,
        color: Colors.amberAccent,
      );
      return;
    }

    // Calculate instant 30% payout vs 100% full payout for route flights
    double fullRouteCoins = 0.0;
    for (final f in gs.activeFlights) {
      fullRouteCoins += f.rewardCoins;
    }
    final double emergencyCoins = fullRouteCoins * 0.30;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF162032),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: Colors.redAccent, width: 2),
        ),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.redAccent, size: 28),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'EMERGENCY LANDING',
                style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900, letterSpacing: 0.8),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Immediately recall all airborne aircraft to tarmac?',
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
            if (activeRoutesCount > 0) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF223048),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white12),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Full Route Reward:', style: TextStyle(color: Colors.white60, fontSize: 11)),
                        Text(
                          '+${formatNumber(fullRouteCoins)} coins',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                      ],
                    ),
                    const Divider(color: Colors.white24, height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Emergency Payout (30%):', style: TextStyle(color: Colors.amberAccent, fontSize: 11, fontWeight: FontWeight.bold)),
                        Text(
                          '+${formatNumber(emergencyCoins)} coins',
                          style: const TextStyle(color: Colors.amberAccent, fontWeight: FontWeight.w900, fontSize: 13),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
            if (trackPlanesCount > 0) ...[
              const SizedBox(height: 10),
              Text(
                '• $trackPlanesCount racetrack plane(s) will safely touch down on the apron.',
                style: const TextStyle(color: Colors.cyanAccent, fontSize: 11.5),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: Colors.white60)),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent.shade700,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            ),
            icon: const Icon(Icons.flight_land_rounded, size: 18),
            label: const Text('LAND ALL NOW', style: TextStyle(fontWeight: FontWeight.w900)),
            onPressed: () {
              Navigator.pop(ctx);

              // 1. Land route flights for 30% payout
              final landedRoutes = gs.emergencyLandAllFlights(ratio: 0.30);

              // 2. Land racetrack planes
              _triggerEmergencyLanding(gs);

              if (landedRoutes > 0) {
                _showGlowNotification(
                  message: 'Emergency payout: +${formatNumber(emergencyCoins)} coins ($landedRoutes routes landed)!',
                  icon: Icons.monetization_on,
                  color: Colors.amberAccent,
                );
              }
            },
          ),
        ],
      ),
    );
  }

  void _triggerEmergencyLanding(GameState gs) {
    if (_isLanding) return;
    SoundService().hapticHeavy();
    if (gs.trackPlanes.isEmpty) {
      _showGlowNotification(
        message: 'No planes airborne to land',
        icon: Icons.warning_amber_rounded,
        color: Colors.amberAccent,
      );
      return;
    }

    setState(() {
      _isLanding = true;
      _landingPlanes = List<TrackPlane>.from(gs.trackPlanes);
    });

    _landingController?.forward(from: 0.0).then((_) {
      if (!mounted) return;
      final landedCount = gs.recallAllPlanesFromRace();
      setState(() {
        _isLanding = false;
        _landingPlanes.clear();
      });
      _showGlowNotification(
        message: 'All $landedCount planes safely landed!',
        icon: Icons.flight_land_rounded,
        color: Colors.greenAccent,
      );
    });
  }

  Widget _buildManeuverButton(BuildContext context, GameState gs) {
    final isUnlocked = gs.highestDiscoveredLevel >= 5;

    return GestureDetector(
      onTap: () {
        context.read<AdService>().notifyActionClick(context: context);
        if (isUnlocked) {
          showDialog(
            context: context,
            builder: (_) => const ManeuverSelectionDialog(),
          );
        } else {
          _showGlowNotification(
            message: 'Reach plane level 5 to unlock Aerobatic Maneuvers! (Highest: LV.${gs.highestDiscoveredLevel})',
            icon: Icons.lock_outline_rounded,
            color: Colors.amberAccent,
          );
        }
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: isUnlocked
                  ? const LinearGradient(
                      colors: [Color(0xFF00E5FF), Color(0xFF7C4DFF)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    )
                  : null,
              color: isUnlocked ? null : const Color(0xFF1B2A3D).withValues(alpha: 0.6),
              border: Border.all(
                color: isUnlocked ? Colors.cyanAccent : Colors.white24,
                width: isUnlocked ? 2 : 1.2,
              ),
              boxShadow: isUnlocked
                  ? [
                      BoxShadow(
                        color: Colors.cyanAccent.withValues(alpha: 0.5),
                        blurRadius: 10,
                        spreadRadius: 1.5,
                      ),
                    ]
                  : [],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Icon(
                  isUnlocked ? Icons.airplanemode_active_rounded : Icons.lock_outline_rounded,
                  color: isUnlocked ? Colors.white : Colors.white38,
                  size: 22,
                ),
              ],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            isUnlocked ? 'Maneuver' : 'LV.5',
            style: TextStyle(
              color: isUnlocked ? Colors.cyanAccent : Colors.white38,
              fontSize: 9.5,
              fontWeight: FontWeight.bold,
              shadows: isUnlocked
                  ? [
                      Shadow(color: Colors.cyanAccent.withValues(alpha: 0.8), blurRadius: 6),
                    ]
                  : null,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBinBasketTarget(BuildContext context, GameState gs) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      transitionBuilder: (child, animation) {
        return ScaleTransition(
          scale: CurvedAnimation(parent: animation, curve: Curves.easeOutBack),
          child: FadeTransition(opacity: animation, child: child),
        );
      },
      child: gs.isDraggingPlane
          ? DragTarget<int>(
              key: const ValueKey('active_bin_basket'),
              onAcceptWithDetails: (details) {
                final refund = gs.recyclePlane(details.data);
                gs.setDraggingPlane(false);
                if (refund > 0) {
                  SoundService().hapticHeavy();
                  _showGlowNotification(
                    message: 'Plane dumped into bin! +${formatNumber(refund)} coins refunded',
                    icon: Icons.delete_sweep_rounded,
                    color: Colors.orangeAccent,
                  );
                }
              },
              builder: (context, candidates, rejected) {
                final isHovered = candidates.isNotEmpty;

                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isHovered
                            ? Colors.red.shade700
                            : const Color(0xFF1E2A38),
                        border: Border.all(
                          color: isHovered ? Colors.amberAccent : Colors.redAccent,
                          width: isHovered ? 2.5 : 1.8,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: (isHovered ? Colors.amberAccent : Colors.redAccent).withValues(alpha: isHovered ? 0.75 : 0.45),
                            blurRadius: isHovered ? 16 : 10,
                            spreadRadius: isHovered ? 2 : 1,
                          ),
                        ],
                      ),
                      child: Center(
                        child: Icon(
                          isHovered ? Icons.delete_forever_rounded : Icons.delete_outline_rounded,
                          color: isHovered ? Colors.amberAccent : Colors.redAccent,
                          size: 28,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isHovered ? 'DROP TO DUMP' : 'DROP HERE',
                      style: TextStyle(
                        color: isHovered ? Colors.amberAccent : Colors.redAccent,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.5,
                        shadows: [
                          Shadow(
                            color: Colors.black.withValues(alpha: 0.8),
                            blurRadius: 4,
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            )
          : const SizedBox(
              key: ValueKey('empty_bin_basket'),
              height: 0,
            ),
    );
  }

  Widget _buildEmergencyLandingButton(BuildContext context, GameState gs) {
    final hasPlanes = gs.trackPlanes.isNotEmpty;

    return GestureDetector(
      onTap: () => _showEmergencyLandingConfirmDialog(context, gs),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: hasPlanes
                ? [const Color(0xFFFF3D00), const Color(0xFFFF9100)]
                : [const Color(0xFF263238), const Color(0xFF1E2838)],
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: hasPlanes ? Colors.amberAccent : Colors.white24,
            width: hasPlanes ? 1.6 : 1.0,
          ),
          boxShadow: hasPlanes
              ? [
                  BoxShadow(
                    color: Colors.deepOrangeAccent.withValues(alpha: 0.45),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              hasPlanes ? Icons.warning_rounded : Icons.warning_amber_rounded,
              color: hasPlanes ? Colors.white : Colors.white38,
              size: 18,
            ),
            const SizedBox(width: 6),
            Text(
              hasPlanes
                  ? 'EMERGENCY LANDING (${gs.trackPlanes.length})'
                  : 'EMERGENCY LANDING',
              style: TextStyle(
                color: hasPlanes ? Colors.white : Colors.white38,
                fontWeight: FontWeight.w900,
                fontSize: 10.5,
                letterSpacing: 0.7,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGlowNotification() {
    return SizedBox(
      height: 30,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        transitionBuilder: (child, animation) {
          final curve = CurvedAnimation(parent: animation, curve: Curves.easeOutBack);
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.4),
                end: Offset.zero,
              ).animate(curve),
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.85, end: 1.0).animate(curve),
                child: child,
              ),
            ),
          );
        },
        child: _activeNotification == null
            ? const SizedBox.shrink()
            : Container(
                key: ValueKey(_activeNotification!.id),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFF0C1826).withValues(alpha: 0.95),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: _activeNotification!.color,
                    width: 1.6,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: _activeNotification!.color.withValues(alpha: 0.55),
                      blurRadius: 14,
                      spreadRadius: 1,
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _activeNotification!.icon,
                      color: _activeNotification!.color,
                      size: 15,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _activeNotification!.message,
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 11,
                        letterSpacing: 0.3,
                        shadows: [
                          Shadow(
                            color: _activeNotification!.color.withValues(alpha: 0.8),
                            blurRadius: 6,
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

  Widget _buildLandingAnimationOverlay(double w, double h) {
    final trackPath = RacetrackWidget.getTrackPath(w, h);

    return AnimatedBuilder(
      animation: _landingController!,
      builder: (context, child) {
        final t = _landingController!.value;
        final curve = Curves.easeInOutCubic.transform(t);

        // Center Apron dimensions for slot center mapping
        const gridWidth = 254.0;
        const colWidth = (gridWidth - 8.0 - 8.0) / 3.0; // ~79.33
        const tileHeight = colWidth / 0.90; // ~88.1
        const gridHeight = 4 * tileHeight + 3 * 4.0 + 8.0; // ~372.4
        final apronAvailableHeight = h - 130.0;
        final gridLeft = (w - gridWidth) / 2.0;
        final gridTop = 4.0 + ((apronAvailableHeight - gridHeight) / 2.0).clamp(0.0, 100.0);

        return Stack(
          children: [
            for (final plane in _landingPlanes) ...[
              () {
                final startPosAngle = RacetrackWidget.getPositionAndAngle(trackPath, plane.progress);
                final startOffset = startPosAngle.offset;

                final slotIdx = (plane.slotIndex >= 0 && plane.slotIndex < 12) ? plane.slotIndex : 0;
                final col = slotIdx % 3;
                final row = slotIdx ~/ 3;
                final targetX = gridLeft + 4.0 + col * (colWidth + 4.0) + (colWidth / 2.0);
                final targetY = gridTop + 4.0 + row * (tileHeight + 4.0) + (tileHeight / 2.0);
                final targetOffset = Offset(targetX, targetY);

                final currentPos = Offset.lerp(startOffset, targetOffset, curve)!;
                final currentAngle = _lerpAngle(startPosAngle.angle + (pi / 2), -pi / 2, curve);
                final currentScale = 1.0 - (0.35 * curve);

                return Positioned(
                  left: currentPos.dx - 28,
                  top: currentPos.dy - 28,
                  child: Transform.rotate(
                    angle: currentAngle,
                    child: Transform.scale(
                      scale: currentScale,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          if (t < 0.95)
                            Transform.translate(
                              offset: Offset(0, (1.0 - curve) * 12.0),
                              child: Container(
                                width: 34 * (1.0 - 0.3 * curve),
                                height: 16 * (1.0 - 0.3 * curve),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.35 * (1.0 - curve)),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                          PlaneArtwork(
                            level: plane.level,
                            size: 56,
                            isFlying: true,
                          ),
                          if (t > 0.65)
                            Opacity(
                              opacity: (1.0 - ((t - 0.65) / 0.35)).clamp(0.0, 1.0),
                              child: Container(
                                width: 56 * ((t - 0.65) / 0.35 + 0.5),
                                height: 56 * ((t - 0.65) / 0.35 + 0.5),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.cyanAccent, width: 2),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              }(),
            ],
          ],
        );
      },
    );
  }

  double _lerpAngle(double a, double b, double t) {
    var diff = (b - a) % (2 * pi);
    if (diff > pi) diff -= 2 * pi;
    return a + diff * t;
  }
}
