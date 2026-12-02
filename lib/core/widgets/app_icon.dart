import 'package:flutter/widgets.dart';

import '../theme/app_theme.dart';

/// The outline icon set from the mobile design demo (docs/design/demos/assets/demo.js):
/// 24 × 24 viewBox, 1.8 stroke, round caps and joins.
enum AppIcons {
  lock(['M7 10V7a5 5 0 0 1 10 0v3', 'R5 10 14 10 2']),
  unlock(['M7 10V7a5 5 0 0 1 9.6-2', 'R5 10 14 10 2']),
  edit(['M4 20h4L19 9l-4-4L4 16z', 'M14 6l4 4']),
  hourglass(['M7 3h10M7 21h10M8 3c0 5 8 5 8 9s-8 4-8 9M16 3c0 5-8 5-8 9s8 4 8 9']),
  clock(['O12 12 9', 'M12 7v5l3 2']),
  calendar(['R4 5 16 15 2', 'M4 10h16M9 3v4M15 3v4']),
  bell(['M6 16V11a6 6 0 0 1 12 0v5l2 2H4z', 'M10 20a2 2 0 0 0 4 0']),
  home(['M4 11l8-7 8 7v9h-5v-6H9v6H4z']),
  user(['O12 8 4', 'M4 21a8 8 0 0 1 16 0']),
  plus(['M12 5v14M5 12h14']),
  arrow(['M5 12h14M13 6l6 6-6 6']),
  back(['M19 12H5M11 6l-6 6 6 6']),
  grid(['R4 4 7 7 1.5', 'R13 4 7 7 1.5', 'R4 13 7 7 1.5', 'R13 13 7 7 1.5']),
  list(['R4 5 5 5 1', 'R4 14 5 5 1', 'M12 7.5h8M12 16.5h8']),
  filter(['M4 6h16M7 12h10M10 18h4']),
  sparkle(['M12 3l1.8 5.2L19 10l-5.2 1.8L12 17l-1.8-5.2L5 10l5.2-1.8z', 'M19 15l.8 2.2L22 18l-2.2.8L19 21l-.8-2.2L16 18l2.2-.8z']),
  camera(['M4 8h3l2-3h6l2 3h3v11H4z', 'O12 13 3.5']),
  image(['R3 5 18 14 2', 'O9 10 2', 'M21 16l-5-5-9 8']),
  tag(['M3 12V4h8l10 10-8 8z', 'O7.5 8.5 1.5']),
  check(['M5 12l5 5L20 7']),
  x(['M6 6l12 12M18 6L6 18']),
  mail(['R3 5 18 14 2', 'M3 7l9 6 9-6']),
  trash(['M4 7h16M10 11v6M14 11v6M6 7l1 13h10l1-13M9 7V4h6v3']),
  upload(['M12 16V4M7 9l5-5 5 5', 'M4 16v4h16v-4']),
  search(['O11 11 7', 'M20 20l-4-4']),
  chevronDown(['M6 9l6 6 6-6']),
  chevronRight(['M9 6l6 6-6 6']),
  eye(['M2 12s4-7 10-7 10 7 10 7-4 7-10 7S2 12 2 12z', 'O12 12 3']),
  eyeOff(['M2 12s4-7 10-7 10 7 10 7-4 7-10 7S2 12 2 12z', 'O12 12 3', 'M4 4l16 16']),
  logout(['M15 4h4v16h-4M10 8l-4 4 4 4M6 12h10']),
  globe(['O12 12 9', 'M3 12h18M12 3c3 3 3 15 0 18M12 3c-3 3-3 15 0 18']),
  // The demo's ♡ glyph, drawn so no fallback font is fetched for it (NFR-03).
  heart(['M12 20s-8-4.8-8-10.5A4.5 4.5 0 0 1 12 6.8a4.5 4.5 0 0 1 8 2.7C20 15.2 12 20 12 20z']);

  const AppIcons(this.shapes);

  /// SVG path data, or `R x y w h rx` for a rounded rect, or `O cx cy r` for a circle.
  final List<String> shapes;

  Path get path {
    final out = Path();
    for (final s in shapes) {
      if (s.startsWith('R')) {
        final n = _numbers(s.substring(1));
        out.addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(n[0], n[1], n[2], n[3]), Radius.circular(n[4])));
      } else if (s.startsWith('O')) {
        final n = _numbers(s.substring(1));
        out.addOval(Rect.fromCircle(center: Offset(n[0], n[1]), radius: n[2]));
      } else {
        out.addPath(parseSvgPath(s), Offset.zero);
      }
    }
    return out;
  }
}

final _number = RegExp(r'-?(?:\d+\.?\d*|\.\d+)');
List<double> _numbers(String s) => [for (final m in _number.allMatches(s)) double.parse(m[0]!)];

/// Parses SVG path data (M L H V C S Q T A Z, absolute and relative). Enough for the demo's icons and art.
Path parseSvgPath(String d) {
  final path = Path();
  var cur = Offset.zero, start = Offset.zero;
  Offset? lastCtrl; // for S
  Offset? lastQuad; // for T
  for (final m in RegExp(r'([MLHVCSQTAZmlhvcsqtaz])([^MLHVCSQTAZmlhvcsqtaz]*)').allMatches(d)) {
    final cmd = m[1]!;
    final n = _numbers(m[2]!);
    final rel = cmd == cmd.toLowerCase();
    final base = cmd.toUpperCase();
    if (base == 'Z') {
      path.close();
      cur = start;
      lastCtrl = null;
      continue;
    }
    final size = const {'M': 2, 'L': 2, 'H': 1, 'V': 1, 'C': 6, 'S': 4, 'Q': 4, 'T': 2, 'A': 7}[base]!;
    for (var i = 0; i + size <= n.length; i += size) {
      final o = rel ? cur : Offset.zero;
      Offset p(int k) => Offset(n[i + k], n[i + k + 1]) + o;
      if (base != 'Q' && base != 'T') lastQuad = null;
      switch (base) {
        case 'M' when i == 0:
          cur = start = p(0);
          path.moveTo(cur.dx, cur.dy);
          lastCtrl = null;
        case 'M' || 'L':
          cur = p(0);
          path.lineTo(cur.dx, cur.dy);
          lastCtrl = null;
        case 'H':
          cur = Offset(n[i] + (rel ? cur.dx : 0), cur.dy);
          path.lineTo(cur.dx, cur.dy);
          lastCtrl = null;
        case 'V':
          cur = Offset(cur.dx, n[i] + (rel ? cur.dy : 0));
          path.lineTo(cur.dx, cur.dy);
          lastCtrl = null;
        case 'C':
          final c1 = p(0), c2 = p(2), e = p(4);
          path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, e.dx, e.dy);
          lastCtrl = c2;
          cur = e;
        case 'S':
          final c1 = lastCtrl == null ? cur : cur * 2 - lastCtrl;
          final c2 = p(0), e = p(2);
          path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, e.dx, e.dy);
          lastCtrl = c2;
          cur = e;
        case 'Q':
          final c = p(0), e = p(2);
          path.quadraticBezierTo(c.dx, c.dy, e.dx, e.dy);
          lastQuad = c;
          lastCtrl = null;
          cur = e;
        case 'T':
          final c = lastQuad == null ? cur : cur * 2 - lastQuad, e = p(0);
          path.quadraticBezierTo(c.dx, c.dy, e.dx, e.dy);
          lastQuad = c;
          lastCtrl = null;
          cur = e;
        case 'A':
          final e = Offset(n[i + 5], n[i + 6]) + o;
          path.arcToPoint(e, radius: Radius.elliptical(n[i], n[i + 1]), rotation: n[i + 2], largeArc: n[i + 3] != 0, clockwise: n[i + 4] != 0);
          cur = e;
          lastCtrl = null;
      }
    }
  }
  return path;
}

/// The demo's `.heart` (rose400) at the end of a line of text.
WidgetSpan heartSpan(double size) => WidgetSpan(
      alignment: PlaceholderAlignment.middle,
      child: Padding(padding: const EdgeInsets.only(left: 4), child: AppIcon(AppIcons.heart, size: size, color: AppArt.petalDeep, strokeWidth: 1.6)),
    );

/// One demo icon, stroked in [color] (defaults to the ambient icon colour).
class AppIcon extends StatelessWidget {
  const AppIcon(this.icon, {super.key, this.size = 24, this.color, this.strokeWidth = 1.8, this.semanticLabel});

  final AppIcons icon;
  final double size;
  final Color? color;
  final double strokeWidth;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = color ?? IconTheme.of(context).color ?? AppColors.text;
    // Align keeps the icon at its own size when a parent (an input's prefix slot) forces a bigger box.
    final paint = Align(
      widthFactor: 1,
      heightFactor: 1,
      child: SizedBox.square(dimension: size, child: CustomPaint(painter: _IconPainter(icon, c, strokeWidth))),
    );
    return semanticLabel == null ? ExcludeSemantics(child: paint) : Semantics(label: semanticLabel, child: paint);
  }
}

class _IconPainter extends CustomPainter {
  _IconPainter(this.icon, this.color, this.strokeWidth);

  final AppIcons icon;
  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    canvas.drawPath(
      icon.path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_IconPainter old) => old.icon != icon || old.color != color || old.strokeWidth != strokeWidth;
}
