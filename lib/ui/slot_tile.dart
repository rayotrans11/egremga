import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../game/game_state.dart';
import '../services/sound_service.dart';
import 'plane_artwork.dart';

class SlotTile extends StatefulWidget {
  final int index;

  const SlotTile({super.key, required this.index});

  @override
  State<SlotTile> createState() => _SlotTileState();
}

class _SlotTileState extends State<SlotTile> with TickerProviderStateMixin {
  late final AnimationController _shake;
  late final AnimationController _pop;
  late final AnimationController _ghost;

  int _lastHandledMergeId = -1;

  @override
  void initState() {
    super.initState();
    // 1. Shake & wobble animation (anticipation 450ms)
    _shake = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );

    // 2. Pop-in bounce overshoot animation (result of merge: 400ms)
    _pop = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
      value: 1.0,
    );

    // 3. Ghost spin-and-shrink animation (source plane shrinking away: 300ms)
    _ghost = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
  }

  @override
  void dispose() {
    _shake.dispose();
    _pop.dispose();
    _ghost.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gs = context.watch<GameState>();
    if (widget.index >= gs.slots.length) return const SizedBox.shrink();

    final slot = gs.slots[widget.index];

    // Listen for merge state / merge events
    if (slot.merging && !_shake.isAnimating) {
      _shake.forward(from: 0.0);
    } else if (!slot.merging && _shake.isAnimating) {
      _shake.stop();
      _shake.reset();
    }

    final ev = gs.lastMerge;
    if (ev != null && ev.id != _lastHandledMergeId) {
      if (ev.to == widget.index) {
        _lastHandledMergeId = ev.id;
        _pop.forward(from: 0.0);
      } else if (ev.from == widget.index) {
        _lastHandledMergeId = ev.id;
        _ghost.forward(from: 0.0);
      }
    }


    return DragTarget<int>(
      onWillAcceptWithDetails: (details) {
        if (details.data == widget.index) return false;
        // Do NOT allow dropping or merging onto an unopened gift box or merging slot
        if (slot.isGiftBox || slot.merging) return false;
        final src = gs.slots[details.data];
        if (src.merging) return false;
        return true;
      },
      onAcceptWithDetails: (details) {
        if (slot.isGiftBox || slot.merging) return;
        gs.moveOrMerge(details.data, widget.index);
      },
      builder: (context, candidateData, rejectedData) {
        final bool isHovered = candidateData.isNotEmpty;
        int? dragIdx;
        bool canMerge = false;
        if (isHovered && candidateData.first != null) {
          dragIdx = candidateData.first;
          if (dragIdx != null && dragIdx >= 0 && dragIdx < gs.slots.length) {
            final dragSlot = gs.slots[dragIdx];
            if (!slot.isEmpty && !dragSlot.isEmpty && slot.level == dragSlot.level) {
              canMerge = true;
            }
          }
        }

        Color borderColor;
        Color bgColor;
        if (isHovered) {
          if (canMerge) {
            borderColor = Colors.greenAccent;
            bgColor = Colors.greenAccent.withValues(alpha: 0.25);
          } else {
            borderColor = Colors.cyanAccent;
            bgColor = Colors.cyanAccent.withValues(alpha: 0.20);
          }
        } else {
          borderColor = const Color(0xFF3F4F6B).withValues(alpha: 0.5);
          bgColor = const Color(0xFF263248).withValues(alpha: 0.65);
        }

        return Container(
          margin: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: borderColor,
              width: isHovered ? 2.2 : 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: isHovered && canMerge
                    ? Colors.greenAccent.withValues(alpha: 0.35)
                    : Colors.black.withValues(alpha: 0.25),
                blurRadius: isHovered ? 6 : 3,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Purple runway marker line when empty
              if (slot.isEmpty)
                Container(
                  width: 28,
                  height: 5,
                  decoration: BoxDecoration(
                    color: const Color(0xFF8E24AA).withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),

              // Content: Gift Box OR Plane
              if (slot.isGiftBox)
                _buildGiftBox(context, gs, widget.index)
              else if (!slot.isEmpty)
                _buildPlaneWithAnimations(context, gs, slot, widget.index),
            ],
          ),
        );
      },
    );
  }

  Widget _buildGiftBox(BuildContext context, GameState gs, int idx) {
    return GestureDetector(
      onTap: () {
        SoundService().hapticSuccess();
        gs.openGiftBox(idx);
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.purpleAccent.withValues(alpha: 0.6),
                  blurRadius: 8,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: const Icon(Icons.card_giftcard_rounded, color: Colors.amberAccent, size: 30),
          ),
          const SizedBox(height: 2),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            decoration: BoxDecoration(
              color: const Color(0xFF9C27B0),
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Text('TAP', style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildPlaneWithAnimations(BuildContext context, GameState gs, GridSlot slot, int idx) {
    // If plane is currently racing on track
    if (slot.isRacing) {
      return GestureDetector(
        onTap: () {
          gs.recallPlaneFromRace(idx);
        },
        child: Stack(
          alignment: Alignment.center,
          children: [
            ColorFiltered(
              colorFilter: const ColorFilter.matrix(<double>[
                0.2126, 0.7152, 0.0722, 0, 0,
                0.2126, 0.7152, 0.0722, 0, 0,
                0.2126, 0.7152, 0.0722, 0, 0,
                0,      0,      0,      0.45, 0,
              ]),
              child: _buildPlaneContent(slot.level, isRacing: true),
            ),
            Positioned(
              top: 2,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: Colors.black87,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: Colors.cyanAccent, width: 1),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.cyanAccent.withValues(alpha: 0.5),
                      blurRadius: 4,
                    ),
                  ],
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.flight_takeoff_rounded, color: Colors.cyanAccent, size: 9),
                    SizedBox(width: 2),
                    Text(
                      'RACING',
                      style: TextStyle(
                        color: Colors.cyanAccent,
                        fontSize: 7.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    // Compose Shake, Pop, and Ghost transforms
    return AnimatedBuilder(
      animation: Listenable.merge([_shake, _pop, _ghost]),
      builder: (context, child) {
        double dx = 0.0;
        double rot = 0.0;
        double scale = 1.0;

        // 1. Shake & wobble (growing intensity up to 450ms)
        if (_shake.isAnimating) {
          final t = _shake.value;
          final intensity = t * 7.0; // grows from 0 to 7px
          dx = sin(t * 32.0) * intensity;
          rot = sin(t * 26.0) * 0.12 * t;
          scale = 1.0 + (t * 0.08); // swells up to +8%
        }

        // 2. Pop-in with overshoot bounce
        if (_pop.isAnimating) {
          final t = _pop.value;
          // Overshoot curve
          final bounce = sin(t * pi * 1.5) * exp(-t * 3.0);
          scale = (1.0 + bounce * 0.45).clamp(0.5, 1.6);
        }

        // 3. Ghost shrink & spin (for source plane if visible)
        if (_ghost.isAnimating) {
          final t = _ghost.value;
          scale = (1.0 - t).clamp(0.0, 1.0);
          rot = t * pi * 1.5;
        }

        Widget planeWidget = Transform.translate(
          offset: Offset(dx, 0),
          child: Transform.rotate(
            angle: rot,
            child: Transform.scale(
              scale: scale,
              child: child,
            ),
          ),
        );

        // While shaking, add cyan/gold glow overlay
        if (_shake.isAnimating) {
          final glowAlpha = (_shake.value * 0.5).clamp(0.0, 0.7);
          planeWidget = Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.cyanAccent.withValues(alpha: glowAlpha),
                  blurRadius: 16,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: planeWidget,
          );
        }

        return planeWidget;
      },
      child: Draggable<int>(
        onDragStarted: () {
          SoundService().hapticSelection();
          gs.setDraggingPlane(true, idx);
        },
        onDragEnd: (_) {
          gs.setDraggingPlane(false);
        },
        onDraggableCanceled: (_, __) {
          gs.setDraggingPlane(false);
        },
        data: idx,
          feedback: Material(
            color: Colors.transparent,
            child: Transform.scale(
              scale: 1.15,
              child: _buildPlaneContent(slot.level, isDragging: true),
            ),
          ),
          childWhenDragging: Opacity(
            opacity: 0.25,
            child: _buildPlaneContent(slot.level),
          ),
          child: _buildPlaneContent(slot.level),
        ),
      );
  }


  Widget _buildPlaneContent(int level, {bool isDragging = false, bool isRacing = false}) {
    final pillColors = [
      Colors.purple.shade600,
      Colors.green.shade600,
      Colors.red.shade600,
      Colors.amber.shade700,
      Colors.orange.shade700,
      Colors.cyan.shade600,
      Colors.teal.shade600,
      Colors.blue.shade700,
      Colors.deepPurple.shade600,
      Colors.lightGreen.shade700,
      Colors.indigo.shade600,
    ];

    final pillColor = isRacing
        ? Colors.grey.shade600
        : pillColors[(level - 1) % pillColors.length];

    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 48,
            height: 48,
            child: PlaneArtwork(level: level, size: 48),
          ),
          const SizedBox(height: 1),
          // Level pill badge with number
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
            decoration: BoxDecoration(
              color: pillColor,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.white.withValues(alpha: 0.6), width: 1),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.3),
                  blurRadius: 2,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: Text(
              '$level',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
