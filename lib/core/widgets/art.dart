import 'dart:math';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'app_icon.dart';

/// Decorative scenes ported from the demo's art.js (viewBox 400 × 300, "slice" fit). Hidden from assistive technology.

/// A woman in a sun hat in a pink flower field, seen from behind (the Timeline banner).
class HatScene extends StatelessWidget {
  const HatScene({super.key});

  @override
  Widget build(BuildContext context) => ExcludeSemantics(child: CustomPaint(painter: _HatPainter(), child: const SizedBox.expand()));
}

final _petal = parseSvgPath('M0 0C-5-6-7-16-4-24L-1.5-21 0-25 1.5-21 4-24C7-16 5-6 0 0z');

/// The demo's cosmos flower: 8 notched petals and a golden centre.
void _flower(Canvas canvas, double x, double y, double s, [Color c = AppArt.petal, double rot = 0]) {
  canvas
    ..save()
    ..translate(x, y)
    ..rotate(rot * pi / 180)
    ..scale(s / 1.6);
  final fill = Paint()..color = c;
  final edge = Paint()
    ..color = AppColors.rose500.withValues(alpha: .18)
    ..style = PaintingStyle.stroke
    ..strokeWidth = .8;
  for (var a = 0; a < 8; a++) {
    canvas
      ..save()
      ..rotate(a * pi / 4)
      ..drawPath(_petal, fill)
      ..drawPath(_petal, edge)
      ..restore();
  }
  canvas
    ..drawCircle(Offset.zero, 5.5, Paint()..color = AppArt.pollen)
    ..drawCircle(Offset.zero, 3, Paint()..color = AppArt.pollenDeep)
    ..restore();
}

/// preserveAspectRatio="xMidYMid slice" for a 400 × 300 scene.
void _slice(Canvas canvas, Size size) {
  final k = max(size.width / 400, size.height / 300);
  canvas
    ..clipRect(Offset.zero & size)
    ..translate((size.width - 400 * k) / 2, (size.height - 300 * k) / 2)
    ..scale(k);
}

class _HatPainter extends CustomPainter {
  static final _field = parseSvgPath('M0 190 Q120 170 240 186 T400 180 V300 H0z');
  static final _body = parseSvgPath('M232 300 q-6-60 8-92 q18-26 50-26 q32 0 50 26 q14 32 8 92z');
  static final _hair = parseSvgPath('M262 212 q-10 40 -4 88 h70 q6-48-4-88 q-30-18-62 0z');
  static final _crown = parseSvgPath('M258 158 q2-38 34-40 q32 2 34 40z');
  static final _band = parseSvgPath('M259 150 q33 9 66 0 l1 7 q-34 9 -68 0z');

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    _slice(canvas, size);
    const box = Rect.fromLTWH(0, 0, 400, 300);
    canvas
      ..drawRect(
          box,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [AppArt.hatSkyTop, AppArt.hatSkyMid, AppArt.hatSkyLow],
              stops: [0, .55, 1],
            ).createShader(box))
      ..drawOval(
          const Rect.fromLTWH(-100, 15, 400, 300),
          Paint()
            ..shader = RadialGradient(colors: [AppArt.hatSun, AppArt.hatSun.withValues(alpha: 0)])
                .createShader(const Rect.fromLTWH(-100, 15, 400, 300)))
      ..drawPath(_field, Paint()..color = AppArt.hatField);
    const dots = [AppArt.petalPink, AppArt.petalHot, AppArt.petalLight];
    for (var i = 0; i < 22; i++) {
      canvas.drawCircle(Offset(((i * 37) % 400).toDouble(), 196.0 + (i * 13) % 24), 3.0 + i % 3, Paint()..color = dots[i % 3].withValues(alpha: .9));
    }
    final hairBox = _hair.getBounds();
    canvas
      ..drawPath(_body, Paint()..color = AppArt.hatDress)
      ..drawPath(
          _hair,
          Paint()
            ..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [AppArt.hairTop, AppArt.hairLow])
                .createShader(hairBox))
      ..drawOval(Rect.fromCenter(center: const Offset(292, 158), width: 140, height: 34), Paint()..color = AppArt.hatBrim)
      ..drawPath(_crown, Paint()..color = AppArt.hatCrown)
      ..drawPath(_band, Paint()..color = AppArt.hatBand);
    _flower(canvas, 40, 250, 1.6);
    _flower(canvas, 96, 272, 1.2, AppArt.petalPink, 25);
    _flower(canvas, 150, 246, 1, AppArt.petalRose, -10);
    _flower(canvas, 196, 284, 1.3, AppArt.petal);
    _flower(canvas, 376, 262, 1.4, AppArt.petalPink, 12);
    _flower(canvas, 16, 290, 1.1, AppArt.petalHot);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_HatPainter old) => false;
}
