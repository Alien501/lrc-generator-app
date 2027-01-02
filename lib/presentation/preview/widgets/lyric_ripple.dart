import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../../../core/theme/app_motion.dart';

/// The list just jumped by [shift] pixels to put line [around] in place; each line eases in after it, one by one.
class Ripple {
  const Ripple(this.shift, this.around);

  final double shift;
  final int around;
}

/// Apple's spring for moving things into place: no bounce, settling in about 0.4 s.
final _spring = SpringDescription.withDampingRatio(mass: 1, stiffness: math.pow(2 * math.pi / 0.4, 2).toDouble());

/// Each line further down waits this much longer, so the list moves as a wave, not as a slab.
const _stagger = Duration(milliseconds: 35);
const _deepest = 8;

/// One line of the lyrics: follows each [ripple] on its own spring, and blurs with its [distance] from the line being
/// sung, as Apple Music does. [sharp] turns the blur off, for reading while scrolling by hand.
class LyricRipple extends StatefulWidget {
  const LyricRipple({
    super.key,
    required this.index,
    required this.ripple,
    required this.distance,
    required this.sharp,
    required this.child,
  });

  final int index;
  final Ripple? ripple;
  final int distance;
  final bool sharp;
  final Widget child;

  @override
  State<LyricRipple> createState() => _LyricRippleState();
}

class _LyricRippleState extends State<LyricRipple> with SingleTickerProviderStateMixin {
  late final _offset = AnimationController.unbounded(vsync: this);
  Timer? _wait;

  @override
  void didUpdateWidget(LyricRipple old) {
    super.didUpdateWidget(old);
    final ripple = widget.ripple;
    if (ripple == null || identical(ripple, old.ripple) || AppMotion.reduced(context)) return;
    // From where the line is on screen now, so a new line arriving mid-move never makes it jump.
    final from = _offset.value + ripple.shift;
    final velocity = _offset.isAnimating ? _offset.velocity : 0.0;
    _offset.stop();
    _offset.value = from;
    _wait?.cancel();
    final delay = _stagger * (widget.index - ripple.around + 1).clamp(0, _deepest);
    _wait = Timer(delay, () {
      if (mounted) _offset.animateWith(SpringSimulation(_spring, _offset.value, 0, velocity));
    });
  }

  @override
  void dispose() {
    _wait?.cancel();
    _offset.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final blur = widget.sharp ? 0.0 : math.min(widget.distance, 3) * 0.9;
    return AnimatedBuilder(
      animation: _offset,
      builder: (context, child) => Transform.translate(offset: Offset(0, _offset.value), child: child),
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: blur),
        duration: AppMotion.standard,
        curve: AppMotion.easeOut,
        builder: (context, sigma, child) => sigma < 0.05
            ? child!
            : ImageFiltered(
                imageFilter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma, tileMode: TileMode.decal),
                child: child,
              ),
        child: widget.child,
      ),
    );
  }
}
