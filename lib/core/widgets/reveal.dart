import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// The one entrance pattern (spec §8): fade in and rise 12 px once, after an optional stagger.
/// Under reduced motion it shows the child at once.
class Reveal extends StatefulWidget {
  const Reveal({super.key, required this.child, this.index = 0});

  final Widget child;

  /// Stagger position; capped at 8 so long lists don't wait.
  final int index;

  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal> with SingleTickerProviderStateMixin {
  // The stagger is part of the animation (an Interval), so no timer outlives the widget.
  late final _delay = Duration(milliseconds: 50 * widget.index.clamp(0, 8));
  late final _c = AnimationController(vsync: this, duration: AppDurations.slow + _delay);
  late final _curve = CurvedAnimation(
    parent: _c,
    curve: Interval(_delay.inMilliseconds / (_c.duration!.inMilliseconds), 1, curve: AppCurves.standard),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.value = 1;
    } else if (_c.isDismissed) {
      _c.forward();
    }
  }

  @override
  void dispose() {
    _curve.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _curve,
        child: widget.child,
        builder: (_, child) {
          final t = _curve.value;
          return Opacity(opacity: t, child: Transform.translate(offset: Offset(0, 12 * (1 - t)), child: child));
        },
      );
}
