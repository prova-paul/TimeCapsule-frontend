import 'dart:math';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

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
        child: Row(mainAxisSize: MainAxisSize.min, spacing: AppSpacing.sm, children: [
          ExcludeSemantics(child: Icon(Icons.hourglass_bottom_rounded, color: onDark ? AppColors.petal : AppColors.primary)),
          Text('TimeCapsule', style: Theme.of(context).textTheme.titleLarge!.copyWith(color: onDark ? AppColors.surface : AppColors.heading)),
        ]),
      );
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
  const Polaroid({super.key, required this.child, required this.caption, this.angle = .07});

  final Widget child;
  final String caption;
  final double angle;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: Transform.rotate(
          angle: angle,
          child: DecoratedBox(
            decoration: const BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.all(Radius.circular(6)), boxShadow: AppShadows.raised),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.md, AppSpacing.md, AppSpacing.lg),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, spacing: AppSpacing.md, children: [
                AspectRatio(aspectRatio: 1, child: ClipRRect(borderRadius: const BorderRadius.all(Radius.circular(2)), child: child)),
                Text(caption, textAlign: TextAlign.right, style: Theme.of(context).textTheme.titleMedium!.copyWith(fontStyle: FontStyle.italic, fontWeight: FontWeight.w400)),
              ]),
            ),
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
  late final _glow = AnimationController(vsync: this, duration: const Duration(milliseconds: 2500), value: 1);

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

class _HourglassPainter extends CustomPainter {
  _HourglassPainter(this.glow);

  final double glow;

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height, cx = w / 2;
    canvas.drawCircle(Offset(cx, h * .55), w * .55,
        Paint()..shader = RadialGradient(colors: [AppArt.glow.withValues(alpha: AppArt.glow.a * glow), AppArt.glow.withValues(alpha: 0)]).createShader(Rect.fromCircle(center: Offset(cx, h * .55), radius: w * .55)));
    final glass = Path()
      ..moveTo(w * .26, h * .12)
      ..cubicTo(w * .26, h * .38, w * .47, h * .42, w * .47, h * .5)
      ..cubicTo(w * .47, h * .58, w * .26, h * .62, w * .26, h * .88)
      ..lineTo(w * .74, h * .88)
      ..cubicTo(w * .74, h * .62, w * .53, h * .58, w * .53, h * .5)
      ..cubicTo(w * .53, h * .42, w * .74, h * .38, w * .74, h * .12)
      ..close();
    canvas.drawPath(glass, Paint()..color = AppArt.glass);
    final sand = Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [AppArt.sandLight, AppColors.primary]).createShader(Offset.zero & s);
    canvas.drawPath(
        Path()
          ..moveTo(w * .31, h * .2)
          ..lineTo(w * .69, h * .2)
          ..cubicTo(w * .68, h * .36, w * .54, h * .42, w * .5, h * .47)
          ..cubicTo(w * .46, h * .42, w * .32, h * .36, w * .31, h * .2)
          ..close(),
        sand);
    canvas.drawPath(
        Path()
          ..moveTo(w * .29, h * .86)
          ..cubicTo(w * .32, h * .72, w * .46, h * .68, w * .5, h * .65)
          ..cubicTo(w * .54, h * .68, w * .68, h * .72, w * .71, h * .86)
          ..close(),
        sand);
    canvas.drawLine(Offset(cx, h * .47), Offset(cx, h * .66), Paint()
      ..color = AppArt.sandLight
      ..strokeWidth = w * .012);
    canvas.drawPath(glass, Paint()
      ..color = AppColors.secondary.withValues(alpha: .8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * .012);
    final wood = Paint()..color = AppArt.wood;
    for (final y in [h * .05, h * .88]) {
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * .18, y, w * .64, h * .07), Radius.circular(w * .03)), wood);
    }
    for (final x in [w * .2, w * .77]) {
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, h * .1, w * .03, h * .8), Radius.circular(w * .015)), wood);
    }
  }

  @override
  bool shouldRepaint(covariant _HourglassPainter old) => old.glow != glow;
}
