import 'dart:math';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'app_icon.dart';

/// Decorative only (C-25): hidden from assistive technology, never behind text.

/// The hourglass mark and wordmark.
class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.onDark = false, this.header = false});

  final bool onDark;

  /// The landing page's main heading is the product name.
  final bool header;

  @override
  Widget build(BuildContext context) => Semantics(
        header: header,
        child: Row(mainAxisSize: MainAxisSize.min, spacing: 10, children: [
          HourglassMark(color: onDark ? AppArt.petalDeep : AppColors.primary),
          Text('TimeCapsule',
              style: Theme.of(context).textTheme.titleLarge!.copyWith(fontSize: 20, height: 1, color: onDark ? AppColors.surface : AppColors.heading)),
        ]),
      );
}

/// The demo's hourglass mark: frame and sand in one colour (viewBox 40 × 50).
class HourglassMark extends StatelessWidget {
  const HourglassMark({super.key, this.color = AppColors.primary, this.height = 28});

  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) =>
      ExcludeSemantics(child: CustomPaint(size: Size(height * .8, height), painter: _MarkPainter(color)));
}

class _MarkPainter extends CustomPainter {
  _MarkPainter(this.color);

  final Color color;
  static final _caps = parseSvgPath('M6 3h28M6 47h28');
  static final _frame = parseSvgPath('M9 5c0 12 9 14 9 20S9 33 9 45h22c0-12-9-14-9-20s9-8 9-20z');
  static final _sand = parseSvgPath('M12.5 9h15c-1 6-5.5 9-7.5 12-2-3-6.5-6-7.5-12z')
    ..addPath(parseSvgPath('M11 43c1-6 6-8 9-9 3 1 8 3 9 9z'), Offset.zero);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 40);
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(_caps, stroke..strokeWidth = 3.5);
    canvas.drawPath(_frame, stroke..strokeWidth = 2.6);
    canvas.drawPath(_sand, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_MarkPainter old) => old.color != color;
}

/// A spray of cosmos flowers for page corners.
class FlowerSpray extends StatelessWidget {
  const FlowerSpray({super.key, this.size = 180, this.mirror = false});

  final double size;
  final bool mirror;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: IgnorePointer(
          child: Transform.flip(flipX: mirror, child: CustomPaint(size: Size.square(size), painter: _SprayPainter())),
        ),
      );
}

void _flower(Canvas canvas, Offset c, double r, Color color) {
  final petal = Paint()..color = color;
  for (var i = 0; i < 8; i++) {
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(i * pi / 4);
    canvas.drawOval(Rect.fromCenter(center: Offset(0, -r * .55), width: r * .42, height: r * .9), petal);
    canvas.restore();
  }
  canvas.drawCircle(c, r * .22, Paint()..color = AppArt.pollen);
}

class _SprayPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final stem = Paint()
      ..color = AppArt.stem
      ..style = PaintingStyle.stroke
      ..strokeWidth = s.width * .012
      ..strokeCap = StrokeCap.round;
    Offset p(double x, double y) => Offset(x * s.width, y * s.height);
    canvas.drawPath(Path()..moveTo(p(.05, 1).dx, p(.05, 1).dy)..quadraticBezierTo(p(.2, .7).dx, p(.2, .7).dy, p(.42, .5).dx, p(.42, .5).dy), stem);
    canvas.drawPath(Path()..moveTo(p(.15, 1).dx, p(.15, 1).dy)..quadraticBezierTo(p(.35, .85).dx, p(.35, .85).dy, p(.7, .74).dx, p(.7, .74).dy), stem);
    canvas.drawPath(Path()..moveTo(p(0, .9).dx, p(0, .9).dy)..quadraticBezierTo(p(.08, .55).dx, p(.08, .55).dy, p(.14, .28).dx, p(.14, .28).dy), stem);
    _flower(canvas, p(.42, .5), s.width * .13, AppArt.petal);
    _flower(canvas, p(.7, .74), s.width * .11, AppArt.petalLight);
    _flower(canvas, p(.14, .28), s.width * .1, AppArt.petalDeep);
    _flower(canvas, p(.42, .8), s.width * .07, AppArt.petalLight);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// An original sunset scene: two people on a hill (C-21: illustration, no licensed photos).
class SunsetScene extends StatelessWidget {
  const SunsetScene({super.key});

  @override
  Widget build(BuildContext context) => ExcludeSemantics(child: CustomPaint(painter: _SunsetPainter(), child: const SizedBox.expand()));
}

class _SunsetPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final rect = Offset.zero & s;
    canvas.drawRect(rect, Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [AppArt.skyTop, AppArt.skyMid, AppArt.skyLow]).createShader(rect));
    canvas.drawCircle(Offset(s.width * .72, s.height * .6), s.width * .07, Paint()..color = AppArt.sun);
    Path hill(double y, double bump) => Path()
      ..moveTo(0, s.height * y)
      ..quadraticBezierTo(s.width * .5, s.height * (y - bump), s.width, s.height * y)
      ..lineTo(s.width, s.height)
      ..lineTo(0, s.height)
      ..close();
    canvas.drawPath(hill(.66, .08), Paint()..color = AppArt.hillFar);
    canvas.drawPath(hill(.74, .06), Paint()..color = AppArt.hillNear);
    canvas.drawPath(hill(.84, .1), Paint()..color = AppArt.ground);
    final ink = Paint()..color = AppArt.silhouette;
    for (final x in [.43, .51]) {
      canvas.drawCircle(Offset(s.width * x, s.height * .64), s.width * .028, ink);
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(s.width * (x - .04), s.height * .67, s.width * .08, s.height * .12), Radius.circular(s.width * .04)), ink);
    }
    for (final (x, y, r) in [(.08, .92, .06), (.9, .9, .05), (.2, .97, .04)]) {
      _flower(canvas, Offset(s.width * x, s.height * y), s.width * r, AppArt.petal);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// A tilted polaroid with a handwritten-style caption.
class Polaroid extends StatelessWidget {
  const Polaroid({super.key, required this.child, this.caption, this.angle = .07});

  final Widget child;
  final String? caption;
  final double angle;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: Transform.rotate(
          angle: angle,
          // The demo's `.polaroid`: 10 px frame, 56 px chin, caption tilted −3° at the bottom right.
          child: DecoratedBox(
            decoration: const BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.all(Radius.circular(6)), boxShadow: AppShadows.raised),
            child: Stack(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 10, 10, 56),
                child: AspectRatio(aspectRatio: 1 / 1.02, child: ClipRRect(borderRadius: const BorderRadius.all(Radius.circular(2)), child: child)),
              ),
              if (caption case final caption?)
                Positioned(
                  right: 14,
                  bottom: 10,
                  left: 0,
                  child: Transform.rotate(
                    angle: -3 * pi / 180,
                    child: Text.rich(
                      TextSpan(text: caption, children: [heartSpan(15)]),
                      textAlign: TextAlign.right,
                      style: scriptTextStyle.copyWith(fontSize: 16, height: 20 / 16, color: AppColors.heading),
                    ),
                  ),
                ),
            ]),
          ),
        ),
      );
}

/// The large glass hourglass with pink sand (splash, Locked). The glow breathes only when motion is allowed (C-04).
class GlowingHourglass extends StatefulWidget {
  const GlowingHourglass({super.key, this.size = 160});

  final double size;

  @override
  State<GlowingHourglass> createState() => _GlowingHourglassState();
}

class _GlowingHourglassState extends State<GlowingHourglass> with SingleTickerProviderStateMixin {
  late final _glow = AnimationController(vsync: this, duration: const Duration(seconds: 5), value: 1);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _glow.stop();
      _glow.value = 1;
    } else if (!_glow.isAnimating) {
      _glow.repeat(reverse: true, min: .6);
    }
  }

  @override
  void dispose() {
    _glow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: SizedBox(
          width: widget.size,
          height: widget.size * 1.3,
          child: AnimatedBuilder(
            animation: _glow,
            builder: (_, _) => CustomPaint(painter: _HourglassPainter(_glow.value)),
          ),
        ),
      );
}

/// The demo's `TC.bigGlass` (viewBox 200 × 260), painted in its own units.
class _HourglassPainter extends CustomPainter {
  _HourglassPainter(this.glow);

  final double glow;

  static final _frame = parseSvgPath('M52 36 C52 92 96 106 96 130 C96 154 52 168 52 224 H148 C148 168 104 154 104 130 C104 106 148 92 148 36 Z');
  static final _sandTop = parseSvgPath('M60 50 H140 C138 86 108 100 100 122 C92 100 62 86 60 50 Z');
  static final _sandBottom = parseSvgPath('M58 220 C64 182 92 170 100 164 C108 170 136 182 142 220 Z');
  static final _petals = parseSvgPath('M86 206 c3-5 9-5 10 0 c-1 5-7 5-10 0z M108 210 c3-5 9-5 10 0 c-1 5-7 5-10 0z M96 198 c3-5 9-5 10 0 c-1 5-7 5-10 0z');

  @override
  void paint(Canvas canvas, Size s) {
    canvas.scale(s.width / 200);
    // Breathe: opacity .7–1 and scale .94–1.04 as the glow runs .6–1.
    final t = (glow - .6) / .4;
    const c = Offset(100, 140);
    final r = 110 * (.94 + .1 * t);
    canvas.drawCircle(c, r,
        Paint()..shader = RadialGradient(colors: [AppArt.glow.withValues(alpha: .55 * (.7 + .3 * t)), AppArt.glow.withValues(alpha: 0)]).createShader(Rect.fromCircle(center: c, radius: r)));
    // One 120-unit dash of the orbit ellipse (dasharray 120 300), front right.
    canvas.drawArc(Rect.fromCenter(center: const Offset(100, 150), width: 184, height: 48), 0, 1.78, false, Paint()
      ..color = AppArt.petal.withValues(alpha: .55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5);
    final glass = Paint()
      ..shader = LinearGradient(colors: [
        AppColors.surface.withValues(alpha: .22),
        AppColors.surface.withValues(alpha: .05),
        AppColors.surface.withValues(alpha: .18),
      ], stops: const [0, .5, 1]).createShader(const Rect.fromLTRB(52, 36, 148, 224));
    canvas.drawPath(_frame, glass);
    canvas.drawPath(_frame, Paint()
      ..color = AppColors.rose100.withValues(alpha: .8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2);
    Paint sand(Rect r) => Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [AppArt.sandLight, AppColors.rose500]).createShader(r);
    canvas.drawPath(_sandTop, sand(_sandTop.getBounds()));
    canvas.drawPath(_sandBottom, sand(_sandBottom.getBounds()));
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(98.8, 122, 2.4, 62), const Radius.circular(1.2)), Paint()..color = AppArt.sandLight);
    canvas.drawPath(_petals, Paint()..color = AppArt.petal);
    final wood = Paint()..color = AppArt.wood;
    for (final y in [22.0, 222.0]) {
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(38, y, 124, 16), const Radius.circular(6)), wood);
    }
    for (final x in [44.0, 151.0]) {
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, 38, 5, 184), const Radius.circular(2.5)), wood);
    }
  }

  @override
  bool shouldRepaint(covariant _HourglassPainter old) => old.glow != glow;
}
