import 'dart:math';
import 'package:flutter/material.dart';

enum TutorialStep {
  welcome, // Explains objective with Pilot Waving
  mergePlanes, // Highlights slots 0 and 1, shows animated pointing pilot
  launchTrack, // Highlights race start line, guide plane to track
  speedBoost, // Highlights speed boost button
  done,
}

class TutorialOverlay extends StatefulWidget {
  final TutorialStep step;
  final VoidCallback onNextStep;
  final VoidCallback onSkip;

  const TutorialOverlay({
    super.key,
    required this.step,
    required this.onNextStep,
    required this.onSkip,
  });

  @override
  State<TutorialOverlay> createState() => _TutorialOverlayState();
}

class _TutorialOverlayState extends State<TutorialOverlay> with SingleTickerProviderStateMixin {
  late AnimationController _anim;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.step == TutorialStep.done) return const SizedBox.shrink();

    String instruction;
    String subInstruction;
    Color accentColor;
    String pilotImage;
    bool isPointing;

    switch (widget.step) {
      case TutorialStep.welcome:
        instruction = "Welcome Pilot!";
        subInstruction = "I'm Captain Skye! Let's get your airport running. Tap START to begin!";
        accentColor = Colors.cyanAccent;
        pilotImage = 'assets/tutorial/pilot_wave.png';
        isPointing = false;
        break;
      case TutorialStep.mergePlanes:
        instruction = "Merge Planes";
        subInstruction = "Drag two identical planes together to merge them into a higher tier!";
        accentColor = Colors.amberAccent;
        pilotImage = 'assets/tutorial/pilot_point.png';
        isPointing = true;
        break;
      case TutorialStep.launchTrack:
        instruction = "Launch to Track";
        subInstruction = "Drag your plane onto the green START line on the left to start racing!";
        accentColor = Colors.greenAccent;
        pilotImage = 'assets/tutorial/pilot_point.png';
        isPointing = true;
        break;
      case TutorialStep.speedBoost:
        instruction = "Speed Boost!";
        subInstruction = "Tap the Accelerate button on the right for 2X supersonic speed!";
        accentColor = Colors.orangeAccent;
        pilotImage = 'assets/tutorial/pilot_wave.png';
        isPointing = false;
        break;
      case TutorialStep.done:
        return const SizedBox.shrink();
    }

    return Positioned(
      bottom: 125,
      left: 12,
      right: 12,
      child: Material(
        color: Colors.transparent,
        child: AnimatedBuilder(
          animation: _anim,
          builder: (context, child) {
            // Smooth vertical bouncing animation between frames
            final bounce = sin(_anim.value * pi) * 6.0;

            return Transform.translate(
              offset: Offset(0, -bounce),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  // Main Speech Bubble Container
                  Container(
                    margin: const EdgeInsets.only(left: 110),
                    padding: const EdgeInsets.fromLTRB(16, 12, 14, 12),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          const Color(0xFF131B29).withValues(alpha: 0.95),
                          const Color(0xFF0F172A).withValues(alpha: 0.98),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: accentColor.withValues(alpha: 0.85),
                        width: 1.8,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: accentColor.withValues(alpha: 0.4),
                          blurRadius: 18,
                          spreadRadius: 1.5,
                        ),
                        const BoxShadow(
                          color: Colors.black87,
                          blurRadius: 15,
                          offset: Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: accentColor.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: accentColor, width: 1),
                              ),
                              child: Text(
                                isPointing ? 'ACTION' : 'MISSION',
                                style: TextStyle(
                                  color: accentColor,
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.6,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                instruction,
                                style: TextStyle(
                                  color: accentColor,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 13,
                                  letterSpacing: 0.5,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close_rounded, color: Colors.white38, size: 18),
                              onPressed: widget.onSkip,
                              tooltip: 'Skip Tutorial',
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          subInstruction,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.9),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            // Interactive pulsating guidance prompt
                            Row(
                              children: [
                                Icon(
                                  isPointing ? Icons.touch_app_rounded : Icons.flight_takeoff_rounded,
                                  color: accentColor,
                                  size: 15,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  widget.step == TutorialStep.welcome ? 'Ready to fly?' : 'Do it now on screen!',
                                  style: TextStyle(
                                    color: accentColor,
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            // Next / Got It button
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: accentColor,
                                foregroundColor: Colors.black,
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                minimumSize: const Size(60, 28),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                elevation: 4,
                              ),
                              onPressed: widget.onNextStep,
                              child: Text(
                                widget.step == TutorialStep.welcome ? 'START' : 'NEXT',
                                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 11),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Pilot Instructor Character (Animated with Bouncing Transition - Enlarged)
                  Positioned(
                    left: -10,
                    bottom: -16,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 350),
                      transitionBuilder: (child, animation) {
                        return ScaleTransition(
                          scale: CurvedAnimation(parent: animation, curve: Curves.easeOutBack),
                          child: FadeTransition(opacity: animation, child: child),
                        );
                      },
                      child: SizedBox(
                        key: ValueKey(pilotImage),
                        width: 135,
                        height: 175,
                        child: Image.asset(
                          pilotImage,
                          fit: BoxFit.contain,
                          alignment: Alignment.bottomCenter,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
