import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/time/dates.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/decor.dart';

/// Plays the unlock animation over everything, then asks. True means "Yes, Open Capsule";
/// "Maybe Later" and Android back both keep it closed.
Future<bool> showUnlockCeremony(BuildContext context, {required String title, DateTime? sealedAt, required Widget cover}) async {
  final yes = await showGeneralDialog<bool>(
    context: context,
    useRootNavigator: true,
    barrierColor: Colors.transparent,
    transitionDuration: Duration.zero,
    pageBuilder: (_, _, _) => UnlockCeremony(title: title, sealedAt: sealedAt, cover: cover),
  );
  return yes ?? false;
}

/// 0..1 progress of the window [a, b] within [p].
double _seg(double p, double a, double b, [Curve curve = Curves.easeInOut]) => curve.transform(((p - a) / (b - a)).clamp(0.0, 1.0));

/// The six frames: dim and arrive → the hourglass runs out → a burst of light → the flap opens and the photo
/// rises → "Your capsule is ready!" → (Yes) the photo settles as a polaroid on pink.
class UnlockCeremony extends StatefulWidget {
  const UnlockCeremony({super.key, required this.title, this.sealedAt, required this.cover});

  final String title;
  final DateTime? sealedAt;
  final Widget cover;

  @override
  State<UnlockCeremony> createState() => _UnlockCeremonyState();
}

class _UnlockCeremonyState extends State<UnlockCeremony> with TickerProviderStateMixin {
  // Frames 1–4 in one timeline; the windows below are fractions of it.
  late final _story = AnimationController(vsync: this, duration: const Duration(milliseconds: 4200))
    ..addListener(_onTick)
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) _ask();
    });
  late final _ambient = AnimationController(vsync: this, duration: const Duration(seconds: 14)); // petals, sparkles, rings
  late final _outro = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500));
  var _started = false;
  var _asking = false;
  var _buzzed = false;
  var _reduced = false;

  static const _burstAt = .43;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _reduced = MediaQuery.disableAnimationsOf(context);
    if (_reduced) {
      _asking = true; // the opened envelope and the question at once
      _story.value = 1;
    } else {
      _ambient.repeat();
      _story.forward();
    }
  }

  void _onTick() {
    if (!_buzzed && _story.value >= _burstAt) {
      _buzzed = true;
      HapticFeedback.mediumImpact();
    }
  }

  void _ask() {
    if (_asking || !mounted) return;
    setState(() => _asking = true);
  }

  void _skip() {
    if (!_asking && _outro.isDismissed) _story.value = 1;
  }

  void _yes() {
    if (_reduced) return Navigator.pop(context, true);
    setState(() => _asking = false);
    _outro.forward().whenComplete(() {
      if (mounted) Navigator.pop(context, true);
    });
  }

  @override
  void dispose() {
    _story.dispose();
    _ambient.dispose();
    _outro.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: Semantics(
        label: 'Your capsule ${widget.title} is unlocking',
        liveRegion: true,
        child: GestureDetector(
          key: const Key('unlock-ceremony'),
          behavior: HitTestBehavior.opaque,
          onTap: _skip,
          child: LayoutBuilder(
            builder: (context, box) => AnimatedBuilder(
              animation: Listenable.merge([_story, _ambient, _outro]),
              builder: (context, _) => _stage(box.biggest),
            ),
          ),
        ),
      ),
    );
  }

  Widget _stage(Size size) {
    final w = size.width, h = size.height;
    final p = _story.value;
    final t = _ambient.value;
    final o = _outro.value;

    final fadeIn = _seg(p, 0, .12);
    final sky = fadeIn * (1 - _seg(p, .14, .32));
    final sand = _seg(p, .14, .43, Curves.linear);
    final glass = fadeIn * (1 - _seg(p, .45, .58));
    final burst = _seg(p, _burstAt, .52, Curves.easeOut) * (1 - _seg(p, .56, .76));
    final rings = _seg(p, .14, .3) * (1 - .5 * _seg(p, .62, .86));
    final open = _seg(p, .60, .78);
    final rise = _seg(p, .68, .9, Curves.easeOutCubic);
    final settle = _seg(p, .6, .86);
    final pink = _seg(o, 0, .55);
    final stageOut = 1 - _seg(o, 0, .4);

    final envW = math.min(w * .78, 360.0);
    final envH = envW * .66;
    final bob = _reduced ? 0.0 : math.sin(t * math.pi * 2 * 5) * 3;
    final envCenter = Offset(w / 2, h * (.47 + .08 * settle) + bob);
    final envTop = envCenter.dy - envH / 2;
    final glassW = envW * .34;
    final glassH = glassW * 1.45;

    final date = widget.sealedAt == null ? null : shortDate(widget.sealedAt!);
    final lowText = envCenter.dy + envH / 2 + h * .065;

    return Stack(
      clipBehavior: Clip.hardEdge,
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: _NightPainter(center: envCenter, envW: envW, envH: envH, sky: sky, glow: math.max(rings, fadeIn * .5), burst: burst, pink: pink),
          ),
        ),
        Positioned.fill(child: CustomPaint(painter: _PetalsPainter(t: t, opacity: fadeIn, onPink: pink))),
        if (stageOut > 0)
          Positioned.fill(
            child: Opacity(
              opacity: stageOut,
              child: Stack(clipBehavior: Clip.none, children: [
                Positioned.fill(child: CustomPaint(painter: _RingsPainter(center: envCenter, envW: envW, envH: envH, t: t, opacity: rings, front: false))),
                if (glass > 0)
                  Positioned(
                    left: envCenter.dx - glassW / 2,
                    top: envTop - glassH + envH * .05,
                    width: glassW,
                    height: glassH,
                    child: Opacity(opacity: glass, child: CustomPaint(painter: _GlassPainter(sand: sand, glow: .5 + .5 * _seg(p, .14, .43), t: t))),
                  ),
                if (sand > 0 && sand < 1)
                  Positioned.fill(child: CustomPaint(painter: _GlitterPainter(from: Offset(envCenter.dx, envTop + envH * .02), to: Offset(envCenter.dx, envTop + envH * .35), t: t))),
                Positioned(
                  left: envCenter.dx - envW / 2,
                  top: envTop,
                  width: envW,
                  height: envH,
                  child: Transform(
                    alignment: Alignment.center,
                    // Seen a little from above; it tilts as the light breaks out.
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, .0011)
                      ..rotateX(.16)
                      ..rotateZ(-.05 * _seg(p, _burstAt, .6))
                      ..scaleByDouble(1 + .05 * burst, 1 + .05 * burst, 1, 1),
                    child: Envelope(width: envW, open: open, rise: rise, glow: math.max(burst, rings * .4), cover: widget.cover),
                  ),
                ),
                Positioned.fill(child: CustomPaint(painter: _RingsPainter(center: envCenter, envW: envW, envH: envH, t: t, opacity: rings, front: true))),
                if (burst > 0) Positioned.fill(child: CustomPaint(painter: _BurstPainter(center: envCenter.translate(0, -envH * .05), w: w, burst: burst, t: t))),
                Positioned.fill(child: CustomPaint(painter: _SparklesPainter(t: t, opacity: fadeIn))),
                // Frame 1: title and when it was sealed.
                if (p < .22)
                  Positioned(
                    left: 24,
                    right: 24,
                    top: lowText,
                    child: Opacity(
                      opacity: fadeIn * (1 - _seg(p, .14, .22)),
                      child: Column(mainAxisSize: MainAxisSize.min, spacing: 10, children: [
                        _Title(widget.title, size: 30),
                        if (date != null)
                          Row(mainAxisAlignment: MainAxisAlignment.center, spacing: 8, children: [
                            const AppIcon(AppIcons.calendar, size: 17, color: AppUnlock.inkSoft),
                            Text('Sealed on $date', style: const TextStyle(fontFamily: AppFonts.serif, fontSize: 16, color: AppUnlock.inkSoft)),
                          ]),
                      ]),
                    ),
                  ),
                // Frame 2: the countdown is over.
                if (p > .2 && p < .5)
                  Positioned(
                    left: 24,
                    right: 24,
                    top: lowText,
                    child: Opacity(
                      opacity: _seg(p, .2, .28) * (1 - _seg(p, _burstAt, .5)),
                      child: Text(
                        date == null ? 'Opening now' : 'Sealed on $date…\nopening now',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontFamily: AppFonts.serif, fontStyle: FontStyle.italic, fontSize: 20, height: 1.45, color: AppUnlock.inkSoft),
                      ),
                    ),
                  ),
                // Frame 4: the photo is out; the title returns.
                if (p > .8)
                  Positioned(
                    left: 24,
                    right: 24,
                    top: envCenter.dy + envH / 2 + h * .07,
                    child: Opacity(opacity: _seg(p, .8, .95), child: _Title(widget.title, size: 34)),
                  ),
              ]),
            ),
          ),
        if (_asking) _Question(cover: widget.cover, reduced: _reduced, onYes: _yes, onLater: () => Navigator.pop(context, false)),
        if (o > 0) _Final(title: widget.title, date: date, cover: widget.cover, size: size, t: _seg(o, .15, .75, Curves.easeOutCubic)),
      ],
    );
  }
}

class _Title extends StatelessWidget {
  const _Title(this.text, {required this.size, this.color = AppUnlock.ink});

  final String text;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => Text(
        text,
        textAlign: TextAlign.center,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontFamily: AppFonts.serif,
          fontStyle: FontStyle.italic,
          fontSize: size,
          height: 1.2,
          color: color,
          shadows: color == AppUnlock.ink ? const [Shadow(color: AppUnlock.titleGlow, blurRadius: 18)] : null,
        ),
      );
}

/// The pastel-pink envelope, seen from the back: side folds, bottom fold and a flap that folds up
/// in 3D ([open] 0..1) while the cover photo rises out ([rise] 0..1). [glow] lights its edges.
class Envelope extends StatelessWidget {
  const Envelope({super.key, required this.width, required this.open, required this.rise, required this.glow, required this.cover});

  final double width;
  final double open;
  final double rise;
  final double glow;
  final Widget cover;

  @override
  Widget build(BuildContext context) {
    final h = width * .66;
    final angle = open * math.pi * .92;
    final behind = angle > math.pi / 2;
    final flap = Positioned(
      left: 0,
      top: 0,
      width: width,
      height: h * .56,
      child: Transform(
        alignment: Alignment.topCenter,
        transform: Matrix4.identity()
          ..setEntry(3, 2, .0016)
          ..rotateX(-angle),
        child: CustomPaint(painter: _FlapPainter(inside: behind, glow: glow)),
      ),
    );
    final photoW = width * .84;
    return SizedBox(
      width: width,
      height: h,
      child: Stack(clipBehavior: Clip.none, children: [
        Positioned.fill(child: CustomPaint(painter: _EnvelopeBackPainter())),
        if (behind) flap,
        if (open > .3)
          Positioned(
            left: (width - photoW) / 2,
            width: photoW,
            top: h * .1 - rise * h * .95,
            child: Transform.rotate(angle: -.045 * rise, child: _Photo(cover: cover, width: photoW, glow: rise)),
          ),
        Positioned.fill(child: CustomPaint(painter: _EnvelopeFrontPainter(glow: glow))),
        if (!behind) flap,
      ]),
    );
  }
}

/// The cover photo in a white border (a polaroid when [polaroid]).
class _Photo extends StatelessWidget {
  const _Photo({required this.cover, required this.width, this.glow = 0, this.polaroid = false});

  final Widget cover;
  final double width;
  final double glow;
  final bool polaroid;

  @override
  Widget build(BuildContext context) {
    final edge = width * (polaroid ? .045 : .03);
    return Container(
      width: width,
      padding: EdgeInsets.fromLTRB(edge, edge, edge, polaroid ? edge * 2.4 : edge),
      decoration: BoxDecoration(
        color: AppUnlock.photoPaper,
        borderRadius: BorderRadius.circular(polaroid ? 6 : 5),
        boxShadow: [
          const BoxShadow(color: AppUnlock.photoShadow, blurRadius: 18, offset: Offset(0, 6)),
          if (glow > 0) BoxShadow(color: AppUnlock.gold.withValues(alpha: .45 * glow), blurRadius: 28, spreadRadius: 2),
        ],
      ),
      child: ClipRRect(borderRadius: BorderRadius.circular(3), child: AspectRatio(aspectRatio: 4 / 3, child: cover)),
    );
  }
}

/// Frame 5: the question, on a cream card with a small open envelope.
class _Question extends StatelessWidget {
  const _Question({required this.cover, required this.reduced, required this.onYes, required this.onLater});

  final Widget cover;
  final bool reduced;
  final VoidCallback onYes;
  final VoidCallback onLater;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: reduced ? Duration.zero : const Duration(milliseconds: 380),
        curve: AppCurves.standard,
        builder: (context, v, child) => Stack(children: [
          Positioned.fill(child: ColoredBox(color: Colors.black.withValues(alpha: .42 * v))),
          Center(child: Opacity(opacity: v, child: Transform.translate(offset: Offset(0, 28 * (1 - v)), child: child))),
        ]),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Semantics(
              scopesRoute: true,
              namesRoute: true,
              explicitChildNodes: true,
              child: Container(
                clipBehavior: Clip.antiAlias,
                decoration: const BoxDecoration(
                  borderRadius: BorderRadius.all(Radius.circular(28)),
                  gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [AppUnlock.cardTop, AppUnlock.cardLow]),
                  boxShadow: [BoxShadow(color: AppUnlock.cardShadow, blurRadius: 40, offset: Offset(0, 18))],
                ),
                child: Stack(children: [
                  const Positioned(left: -34, bottom: -30, child: Opacity(opacity: .32, child: FlowerSpray(size: 120))),
                  const Positioned(right: -34, bottom: -30, child: Opacity(opacity: .32, child: FlowerSpray(size: 120, mirror: true))),
                  const Positioned(right: -40, top: -44, child: Opacity(opacity: .22, child: FlowerSpray(size: 110, mirror: true))),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 26, 24, 24),
                    child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 34),
                          child: ExcludeSemantics(child: Envelope(width: 128, open: 1, rise: .5, glow: 0, cover: cover)),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Semantics(
                        header: true,
                        child: const Text(
                          'Your capsule is ready!',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontFamily: AppFonts.serif, fontSize: 25, height: 1.25, fontWeight: FontWeight.w500, color: AppColors.heading),
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Would you like to open it?',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontFamily: AppFonts.sans, fontSize: 15, height: 1.4, color: AppColors.text),
                      ),
                      const SizedBox(height: 22),
                      FilledButton(onPressed: onYes, child: const Text('Yes, Open Capsule')),
                      const SizedBox(height: 10),
                      OutlinedButton(onPressed: onLater, child: const Text('Maybe Later')),
                    ]),
                  ),
                ]),
              ),
            ),
          ),
        ),
      );
}

/// Frame 6: on pink, the photo settles as a polaroid above the title.
class _Final extends StatelessWidget {
  const _Final({required this.title, required this.date, required this.cover, required this.size, required this.t});

  final String title;
  final String? date;
  final Widget cover;
  final Size size;
  final double t;

  @override
  Widget build(BuildContext context) {
    final photoW = math.min(size.width * .8, 360.0);
    return Positioned.fill(
      key: const Key('unlock-final'),
      child: Opacity(
        opacity: t,
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Transform.translate(
            offset: Offset(0, 30 * (1 - t)),
            child: Transform.rotate(angle: -.05, child: Transform.scale(scale: .9 + .1 * t, child: _Photo(cover: cover, width: photoW, polaroid: true))),
          ),
          SizedBox(height: size.height * .07),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 24), child: _Title(title, size: 34, color: AppColors.heading)),
          if (date case final d?) ...[
            const SizedBox(height: 10),
            Row(mainAxisAlignment: MainAxisAlignment.center, spacing: 8, children: [
              const AppIcon(AppIcons.calendar, size: 17, color: AppColors.heading),
              Text(d, style: const TextStyle(fontFamily: AppFonts.serif, fontSize: 17, color: AppColors.heading)),
            ]),
          ],
        ]),
      ),
    );
  }
}

// ---- Painters (decorative only: no semantics) ----

/// Midnight navy, frame 1's dusk sky, the pink and gold glow, and frame 6's pink.
class _NightPainter extends CustomPainter {
  _NightPainter({required this.center, required this.envW, required this.envH, required this.sky, required this.glow, required this.burst, required this.pink});

  final Offset center;
  final double envW, envH, sky, glow, burst, pink;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Offset.zero & size;
    canvas.drawRect(r, Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [AppUnlock.nightTop, AppUnlock.nightLow]).createShader(r));
    if (sky > 0) {
      final band = Rect.fromLTWH(0, size.height * .06, size.width, size.height * .42);
      canvas.drawRect(
        band,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppUnlock.duskTop, AppUnlock.duskViolet.withValues(alpha: .8 * sky), AppUnlock.duskRose.withValues(alpha: .85 * sky), AppUnlock.duskLow],
            stops: const [0, .45, .78, 1],
          ).createShader(band),
      );
      // Two far hills, as dusk over water.
      final y = size.height * .4;
      final hills = Path()
        ..moveTo(0, y)
        ..quadraticBezierTo(size.width * .18, y - 34, size.width * .38, y - 8)
        ..quadraticBezierTo(size.width * .62, y - 40, size.width, y - 6)
        ..lineTo(size.width, y + 70)
        ..lineTo(0, y + 70)
        ..close();
      final hillRect = Rect.fromLTWH(0, y - 40, size.width, 110);
      canvas.drawPath(
        hills,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppUnlock.hills.withValues(alpha: .9 * sky), AppUnlock.hills.withValues(alpha: 0)],
            stops: const [.45, 1],
          ).createShader(hillRect),
      );
    }
    void glowAt(Offset c, double radius, List<Color> colors) {
      final rect = Rect.fromCircle(center: c, radius: radius);
      canvas.drawCircle(c, radius, Paint()..shader = RadialGradient(colors: colors).createShader(rect));
    }

    glowAt(center, envW * .95, [AppUnlock.glowPink.withValues(alpha: .32 * glow), AppUnlock.glowPink.withValues(alpha: 0)]);
    // The glow pooled under the envelope.
    canvas.save();
    canvas.translate(center.dx, center.dy + envH * .55);
    canvas.scale(1, .16);
    glowAt(Offset.zero, envW * .62, [AppUnlock.gold.withValues(alpha: .55 * glow), AppUnlock.glowPink.withValues(alpha: .25 * glow), AppUnlock.glowPink.withValues(alpha: 0)]);
    canvas.restore();
    if (burst > 0) glowAt(center, size.width * .95, [AppUnlock.burstGlow.withValues(alpha: .75 * burst), AppUnlock.goldDeep.withValues(alpha: .3 * burst), AppUnlock.goldDeep.withValues(alpha: 0)]);
    if (pink > 0) {
      canvas.drawRect(
        r,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppUnlock.pinkTop, AppUnlock.pinkMid, AppUnlock.pinkLow].map((c) => c.withValues(alpha: pink)).toList(),
            stops: const [0, .55, 1],
          ).createShader(r),
      );
    }
  }

  @override
  bool shouldRepaint(_NightPainter o) => true;
}

class _EnvelopeBackPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final r = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(size.width * .035));
    canvas.drawRRect(r, Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [AppUnlock.envDeep, AppUnlock.envMid]).createShader(r.outerRect));
    // Depth inside the opening.
    final top = Rect.fromLTWH(0, 0, size.width, size.height * .4);
    canvas.drawRect(top, Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [AppUnlock.pocketShade, AppUnlock.pocketShadeClear]).createShader(top));
  }

  @override
  bool shouldRepaint(_EnvelopeBackPainter o) => false;
}

/// Side folds and the bottom fold: the pocket the photo rises out of.
class _EnvelopeFrontPainter extends CustomPainter {
  _EnvelopeFrontPainter({required this.glow});

  final double glow;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final shape = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(w * .035));
    canvas.save();
    canvas.clipRRect(shape);
    final tip = Offset(w * .5, h * .56);
    final left = Path()
      ..moveTo(0, 0)
      ..lineTo(tip.dx, tip.dy)
      ..lineTo(0, h)
      ..close();
    final right = Path()
      ..moveTo(w, 0)
      ..lineTo(tip.dx, tip.dy)
      ..lineTo(w, h)
      ..close();
    final rect = Offset.zero & size;
    canvas.drawPath(left, Paint()..shader = const LinearGradient(colors: [AppUnlock.env, AppUnlock.envMid]).createShader(rect));
    canvas.drawPath(right, Paint()..shader = const LinearGradient(colors: [AppUnlock.envMid, AppUnlock.env]).createShader(rect));
    final bottom = Path()
      ..moveTo(0, h)
      ..lineTo(w * .5, h * .48)
      ..lineTo(w, h)
      ..close();
    canvas.drawShadow(bottom, AppUnlock.foldShadow, 3, false);
    canvas.drawPath(bottom, Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [AppUnlock.envLight, AppUnlock.env]).createShader(Rect.fromLTWH(0, h * .48, w, h * .52)));
    // Folded edges catch the light.
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = Colors.white.withValues(alpha: .6);
    canvas.drawPath(Path()..moveTo(0, h)..lineTo(w * .5, h * .48)..lineTo(w, h), edge);
    canvas.restore();
    // Rim light.
    canvas.drawRRect(
      shape,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = Colors.white.withValues(alpha: .5),
    );
    if (glow > 0) {
      canvas.drawRRect(
        shape.inflate(2),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..color = AppUnlock.gold.withValues(alpha: .55 * glow)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
    }
  }

  @override
  bool shouldRepaint(_EnvelopeFrontPainter o) => o.glow != glow;
}

/// The flap, hinged on the top edge; its inside shows once it folds past upright.
class _FlapPainter extends CustomPainter {
  _FlapPainter({required this.inside, required this.glow});

  final bool inside;
  final double glow;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final flap = Path()
      ..moveTo(0, 0)
      ..lineTo(w, 0)
      ..lineTo(w * .55, h * .9)
      ..quadraticBezierTo(w * .5, h, w * .45, h * .9)
      ..close();
    if (!inside) canvas.drawShadow(flap, AppUnlock.foldShadow, 4, false);
    canvas.drawPath(
      flap,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: inside ? const [AppUnlock.envMid, AppUnlock.envDeep] : const [AppUnlock.envLight, AppUnlock.env],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      Path()
        ..moveTo(0, 0)
        ..lineTo(w * .45, h * .9)
        ..quadraticBezierTo(w * .5, h, w * .55, h * .9)
        ..lineTo(w, 0),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..color = Colors.white.withValues(alpha: inside ? .3 : .7),
    );
    if (glow > 0 && !inside) {
      canvas.drawPath(
        flap,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..color = AppUnlock.gold.withValues(alpha: .4 * glow)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
    }
  }

  @override
  bool shouldRepaint(_FlapPainter o) => o.inside != inside || o.glow != glow;
}

/// A glass hourglass in bronze caps, its warm golden sand running out ([sand] 0..1). viewBox 100 × 145.
class _GlassPainter extends CustomPainter {
  _GlassPainter({required this.sand, required this.glow, required this.t});

  final double sand, glow, t;

  static final _glass = Path()
    ..moveTo(26, 12)
    ..cubicTo(26, 46, 46, 56, 47.5, 72.5)
    ..cubicTo(46, 89, 26, 99, 26, 133)
    ..lineTo(74, 133)
    ..cubicTo(74, 99, 54, 89, 52.5, 72.5)
    ..cubicTo(54, 56, 74, 46, 74, 12)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100);
    final sandPaint = Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [AppUnlock.sandLight, AppUnlock.goldDeep]).createShader(const Rect.fromLTWH(0, 0, 100, 145));
    // Warm halo.
    canvas.drawCircle(const Offset(50, 72), 70, Paint()..shader = RadialGradient(colors: [AppUnlock.gold.withValues(alpha: .5 * glow), AppUnlock.gold.withValues(alpha: 0)]).createShader(Rect.fromCircle(center: const Offset(50, 72), radius: 70)));
    // Posts.
    final wood = Paint()..shader = const LinearGradient(colors: [AppUnlock.woodLight, AppUnlock.woodDark]).createShader(const Rect.fromLTWH(0, 0, 100, 145));
    canvas.drawRRect(RRect.fromLTRBR(15, 10, 19, 135, const Radius.circular(2)), wood);
    canvas.drawRRect(RRect.fromLTRBR(81, 10, 85, 135, const Radius.circular(2)), wood);
    // Glass.
    canvas.drawPath(_glass, Paint()..color = Colors.white.withValues(alpha: .1));
    canvas.save();
    canvas.clipPath(_glass);
    final level = 26 + 44 * sand;
    canvas.drawRect(Rect.fromLTRB(0, level, 100, 73), sandPaint);
    final pile = 6 + 28 * sand;
    canvas.drawPath(
      Path()
        ..moveTo(20, 134)
        ..quadraticBezierTo(50, 134 - pile * 2, 80, 134)
        ..close(),
      sandPaint,
    );
    if (sand > 0 && sand < 1) {
      final stream = Offset(50, 134 - pile);
      canvas.drawLine(const Offset(50, 72), stream, Paint()..color = AppUnlock.gold.withValues(alpha: .4)..strokeWidth = 5..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3));
      canvas.drawLine(const Offset(50, 72), stream, Paint()..color = AppUnlock.sandStream..strokeWidth = 1.4);
    }
    canvas.restore();
    canvas.drawPath(_glass, Paint()..style = PaintingStyle.stroke..strokeWidth = 1.6..color = AppUnlock.glassEdge.withValues(alpha: .7));
    canvas.drawPath(
      Path()
        ..moveTo(32, 20)
        ..cubicTo(32, 40, 40, 50, 44, 58),
      Paint()..style = PaintingStyle.stroke..strokeWidth = 2..strokeCap = StrokeCap.round..color = Colors.white.withValues(alpha: .45),
    );
    // Bronze caps.
    final cap = Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [AppUnlock.bronzeLight, AppUnlock.bronzeDark]).createShader(const Rect.fromLTWH(0, 0, 100, 145));
    canvas.drawRRect(RRect.fromLTRBR(8, 1, 92, 13, const Radius.circular(5)), cap);
    canvas.drawRRect(RRect.fromLTRBR(8, 132, 92, 144, const Radius.circular(5)), cap);
    final shine = Paint()..color = AppUnlock.bronzeShine.withValues(alpha: .6)..strokeWidth = 1.2;
    canvas.drawLine(const Offset(12, 3.5), const Offset(88, 3.5), shine);
    canvas.drawLine(const Offset(12, 134.5), const Offset(88, 134.5), shine);
  }

  @override
  bool shouldRepaint(_GlassPainter o) => true;
}

/// Golden glitter falling from the hourglass into the envelope while the sand runs.
class _GlitterPainter extends CustomPainter {
  _GlitterPainter({required this.from, required this.to, required this.t});

  final Offset from, to;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = math.Random(3);
    for (var i = 0; i < 16; i++) {
      final phase = rnd.nextDouble();
      final k = (phase + t * 9) % 1;
      final x = from.dx + (rnd.nextDouble() - .5) * 26 * k;
      final y = from.dy + (to.dy - from.dy) * k;
      canvas.drawCircle(Offset(x, y), .8 + rnd.nextDouble() * 1.4, Paint()..color = AppUnlock.glitter.withValues(alpha: (1 - k) * .9));
    }
  }

  @override
  bool shouldRepaint(_GlitterPainter o) => true;
}

/// Two glowing orbits around the envelope; the back half is drawn under it, the front half over it.
class _RingsPainter extends CustomPainter {
  _RingsPainter({required this.center, required this.envW, required this.envH, required this.t, required this.opacity, required this.front});

  final Offset center;
  final double envW, envH, t, opacity;
  final bool front;

  @override
  void paint(Canvas canvas, Size size) {
    if (opacity <= 0) return;
    final c = center.translate(0, envH * .1);
    for (final (i, (rx, ry, tilt)) in [(envW * .66, envH * .2, -.06), (envW * .58, envH * .34, .1)].indexed) {
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(tilt);
      // Only the half in front of (or behind) the envelope.
      canvas.clipRect(front ? Rect.fromLTRB(-rx * 2, 0, rx * 2, ry * 2) : Rect.fromLTRB(-rx * 2, -ry * 2, rx * 2, 0));
      final oval = Rect.fromCenter(center: Offset.zero, width: rx * 2, height: ry * 2);
      final start = t * math.pi * 2 * (i == 0 ? 3 : -2);
      canvas.drawArc(oval, start, math.pi * 1.6, false, Paint()..style = PaintingStyle.stroke..strokeWidth = 6..color = AppUnlock.gold.withValues(alpha: .3 * opacity)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
      canvas.drawArc(
        oval,
        start,
        math.pi * 1.6,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..strokeCap = StrokeCap.round
          ..color = AppUnlock.ring.withValues(alpha: .85 * opacity),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_RingsPainter o) => true;
}

/// Frame 3: warm rays breaking out of the envelope.
class _BurstPainter extends CustomPainter {
  _BurstPainter({required this.center, required this.w, required this.burst, required this.t});

  final Offset center;
  final double w, burst, t;

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = math.Random(5);
    final reach = w * .85 * burst;
    final shader = RadialGradient(colors: [AppUnlock.burstCore, AppUnlock.gold.withValues(alpha: .5), AppUnlock.gold.withValues(alpha: 0)], stops: const [0, .35, 1])
        .createShader(Rect.fromCircle(center: center, radius: reach));
    final paint = Paint()
      ..shader = shader
      ..blendMode = BlendMode.plus
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7);
    for (var i = 0; i < 18; i++) {
      final a = i / 18 * math.pi * 2 + t * .8;
      final len = reach * (.55 + rnd.nextDouble() * .45);
      final half = .035 + rnd.nextDouble() * .03;
      canvas.drawPath(
        Path()
          ..moveTo(center.dx, center.dy)
          ..lineTo(center.dx + math.cos(a - half) * len, center.dy + math.sin(a - half) * len)
          ..lineTo(center.dx + math.cos(a + half) * len, center.dy + math.sin(a + half) * len)
          ..close(),
        paint..color = Colors.white.withValues(alpha: .38 * burst),
      );
    }
    canvas.drawCircle(center, w * .2 * burst, Paint()..color = AppUnlock.burstHeart.withValues(alpha: .9 * burst)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 30));
  }

  @override
  bool shouldRepaint(_BurstPainter o) => true;
}

/// Soft pink petals drifting down, larger near the edges.
class _PetalsPainter extends CustomPainter {
  _PetalsPainter({required this.t, required this.opacity, required this.onPink});

  final double t, opacity, onPink;

  static const _colors = [AppArt.petalPink, AppArt.petalRose, AppArt.petalHot, AppUnlock.petalSoft];

  @override
  void paint(Canvas canvas, Size size) {
    if (opacity <= 0) return;
    final rnd = math.Random(11);
    for (var i = 0; i < 18; i++) {
      final x0 = rnd.nextDouble();
      final y0 = rnd.nextDouble();
      final edge = (x0 - .5).abs() * 2; // 0 centre .. 1 edge
      final s = 6 + rnd.nextDouble() * 6 + edge * 8;
      final speed = .6 + rnd.nextDouble() * .8;
      final spin = rnd.nextDouble() * 2 - 1;
      final color = _colors[rnd.nextInt(_colors.length)];
      final alpha = (.55 + rnd.nextDouble() * .4) * opacity * (1 - .4 * onPink);
      final y = ((y0 + t * speed) % 1.15 - .075) * size.height;
      final x = x0 * size.width + math.sin(t * math.pi * 2 * 3 + y0 * 6) * 18;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(y0 * 6 + spin * t * math.pi * 6);
      final petal = Path()
        ..moveTo(0, -s)
        ..quadraticBezierTo(s * .75, -s * .1, 0, s)
        ..quadraticBezierTo(-s * .75, -s * .1, 0, -s)
        ..close();
      canvas.drawPath(
        petal,
        Paint()
          ..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color.lerp(color, Colors.white, .35)!.withValues(alpha: alpha), color.withValues(alpha: alpha)])
              .createShader(Rect.fromCircle(center: Offset.zero, radius: s)),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_PetalsPainter o) => true;
}

/// Tiny twinkling lights across the night.
class _SparklesPainter extends CustomPainter {
  _SparklesPainter({required this.t, required this.opacity});

  final double t, opacity;

  @override
  void paint(Canvas canvas, Size size) {
    if (opacity <= 0) return;
    final rnd = math.Random(23);
    for (var i = 0; i < 40; i++) {
      final pos = Offset(rnd.nextDouble() * size.width, rnd.nextDouble() * size.height);
      final r = .6 + rnd.nextDouble() * 1.2;
      final phase = rnd.nextDouble() * math.pi * 2;
      final twinkle = .25 + .75 * (math.sin(t * math.pi * 2 * 6 + phase) + 1) / 2;
      canvas.drawCircle(pos, r, Paint()..color = AppUnlock.sparkle.withValues(alpha: twinkle * opacity * .8));
    }
  }

  @override
  bool shouldRepaint(_SparklesPainter o) => true;
}
