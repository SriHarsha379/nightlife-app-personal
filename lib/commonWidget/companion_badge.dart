import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'owl_mascot.dart' show OwlMood;

/// Hii's official AI Companion widget — the brand deliverable from CHLEAR.
/// The third "i" of the Hii wordmark inside a liquid-glass speech bubble,
/// its colour following the person's local 24-hour clock (pearl-lavender
/// morning through to Afterglow pink). This replaces the earlier owl
/// mascot placeholder with the actual branded design, while keeping the
/// exact same widget shape (size / mood / glow / ring / animate) so every
/// call site only needed its class name swapped, not rewritten — the real
/// conversation logic behind it (Hii Companion's chat, now just re-skinned)
/// is untouched.
const Color _pink = Color(0xFFFF1CC0);

String _companionAssetForNow() {
  final now = DateTime.now();
  final totalMinutes = now.hour * 60 + now.minute;
  if (totalMinutes >= 360 && totalMinutes < 600) {
    return 'assets/companion/hii-companion-morning.png'; // 06:00–10:00
  }
  if (totalMinutes >= 600 && totalMinutes < 960) {
    return 'assets/companion/hii-companion-daylight.png'; // 10:00–16:00
  }
  if (totalMinutes >= 960 && totalMinutes < 1170) {
    return 'assets/companion/hii-companion-dusk.png'; // 16:00–19:30
  }
  if (totalMinutes >= 1170 || totalMinutes < 60) {
    return 'assets/companion/hii-companion-night.png'; // 19:30–01:00
  }
  return 'assets/companion/hii-companion-afterglow.png'; // 01:00–06:00
}

/// Shared animation driver: gentle breathing scale + bob, and (while
/// "thinking") a slow conversational sway — matches the brand spec's idle
/// and thinking states. Respects "reduce motion".
mixin _CompanionAnimation<T extends StatefulWidget> on State<T>, TickerProviderStateMixin<T> {
  late final AnimationController loop =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2400));

  bool get animate;

  void startCompanionAnimation() {
    if (animate) loop.repeat();
  }

  double get breathe => 1.0 + 0.04 * (0.5 + 0.5 * math.sin(loop.value * math.pi * 2));
  double get bob => math.sin(loop.value * math.pi * 2);

  @override
  void dispose() {
    loop.dispose();
    super.dispose();
  }
}

/// Round companion badge for the floating launcher button and chat header.
/// [glow] adds the soft pulsing halo (used on the floating button).
class CompanionBadge extends StatefulWidget {
  final double size;
  final OwlMood mood;
  final bool glow;
  final bool ring;
  final bool animate;
  const CompanionBadge({
    super.key,
    this.size = 56,
    this.mood = OwlMood.idle,
    this.glow = false,
    this.ring = true,
    this.animate = true,
  });

  @override
  State<CompanionBadge> createState() => _CompanionBadgeState();
}

class _CompanionBadgeState extends State<CompanionBadge>
    with TickerProviderStateMixin, _CompanionAnimation {
  @override
  bool get animate => widget.animate;

  @override
  void initState() {
    super.initState();
    startCompanionAnimation();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final asset = _companionAssetForNow();
    final thinking = widget.mood == OwlMood.thinking;

    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: loop,
        builder: (context, _) {
          final scale = still ? 1.0 : (thinking ? 1.0 : breathe);
          final angle = (!still && thinking) ? math.sin(loop.value * math.pi * 2) * 0.06 : 0.0;
          final pulse = still ? 0.8 : 0.65 + 0.35 * (0.5 + 0.5 * bob);

          return SizedBox(
            width: widget.size * 1.5,
            height: widget.size * 1.5,
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (widget.glow)
                  Container(
                    width: widget.size * 1.5,
                    height: widget.size * 1.5,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(colors: [
                        _pink.withValues(alpha: 0.45 * pulse),
                        _pink.withValues(alpha: 0),
                      ]),
                    ),
                  ),
                if (thinking)
                  Container(
                    width: widget.size * 1.18,
                    height: widget.size * 1.18,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _pink.withValues(alpha: 0.35 + 0.35 * pulse),
                        width: 2.4,
                      ),
                    ),
                  ),
                Transform.rotate(
                  angle: angle,
                  child: Transform.scale(
                    scale: scale,
                    child: Image.asset(asset, width: widget.size, height: widget.size, fit: BoxFit.contain),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// The full-size companion (welcome / empty states).
class CompanionMascot extends StatefulWidget {
  final double size;
  final OwlMood mood;
  final bool animate;
  const CompanionMascot({super.key, this.size = 96, this.mood = OwlMood.idle, this.animate = true});

  @override
  State<CompanionMascot> createState() => _CompanionMascotState();
}

class _CompanionMascotState extends State<CompanionMascot>
    with TickerProviderStateMixin, _CompanionAnimation {
  @override
  bool get animate => widget.animate;

  @override
  void initState() {
    super.initState();
    startCompanionAnimation();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final asset = _companionAssetForNow();
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: loop,
        builder: (context, _) => Transform.translate(
          offset: Offset(0, still ? 0 : bob * widget.size * 0.02),
          child: Transform.scale(
            scale: still ? 1.0 : breathe,
            child: Image.asset(asset, width: widget.size, height: widget.size, fit: BoxFit.contain),
          ),
        ),
      ),
    );
  }
}
