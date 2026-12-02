import 'dart:math';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/decor.dart';

/// The demo's `.auth` page: full-bleed blush with corner flowers, the logo, a serif title, then the form.
/// With [art] it is the `.center` variant (Check your email, Forgot, Reset).
class AuthLayout extends StatelessWidget {
  const AuthLayout({super.key, required this.title, required this.children, this.subtitle, this.art, this.alt});

  final String title;
  final String? subtitle;
  final AuthArt? art;
  final List<Widget> children;

  /// The centred line under the form (`.alt`), e.g. [AuthAlt].
  final Widget? alt;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final center = art != null;
    final align = center ? TextAlign.center : TextAlign.start;
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: AppGradients.blush),
        child: Stack(fit: StackFit.expand, children: [
          const Positioned(top: -30, right: -60, child: FlowerSpray(size: 180, mirror: true)),
          const Positioned(bottom: -40, left: -70, child: FlowerSpray(size: 180)),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 14, AppSpacing.xl, AppSpacing.xxxl),
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Align(
                      alignment: center ? Alignment.center : AlignmentDirectional.centerStart,
                      child: Semantics(
                        link: true,
                        label: 'TimeCapsule home',
                        child: InkWell(
                          onTap: () => context.go('/'),
                          borderRadius: const BorderRadius.all(Radius.circular(AppRadius.control)),
                          child: const ExcludeSemantics(child: BrandLogo()),
                        ),
                      ),
                    ),
                    if (art case final art?) ...[
                      const SizedBox(height: 30),
                      Center(child: ExcludeSemantics(child: CustomPaint(size: const Size(150, 128), painter: _ArtPainter(art)))),
                      const SizedBox(height: AppSpacing.xs + AppSpacing.sm),
                    ] else
                      const SizedBox(height: 22),
                    Semantics(
                      header: true,
                      child: Text(title, textAlign: align, style: text.headlineMedium!.copyWith(fontSize: 30, height: 36 / 30)),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 6),
                      Text(subtitle!, textAlign: align, style: text.bodyLarge!.copyWith(color: AppColors.textSecondary)),
                    ],
                    const SizedBox(height: 26),
                    Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 14, children: children),
                    if (alt != null) ...[const SizedBox(height: AppSpacing.sm), alt!],
                  ]),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

/// The demo's `.with-icon` input. The placeholder is the field's label, so the field keeps its accessible name after typing.
InputDecoration authInput(BuildContext context, String label, AppIcons icon) => InputDecoration(
      labelText: label,
      labelStyle: Theme.of(context).inputDecorationTheme.hintStyle,
      prefixIcon: Padding(padding: const EdgeInsetsDirectional.only(start: 15, end: 7), child: AppIcon(icon, size: 20)),
      prefixIconConstraints: const BoxConstraints(minHeight: 20),
    );

/// The demo's `.btn-lg.btn-block` primary, 6 px below the fields.
class AuthButton extends StatelessWidget {
  const AuthButton(this.label, {super.key, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 6),
        child: FilledButton(style: AppButtonStyles.large, onPressed: onPressed, child: Text(label)),
      );
}

/// The demo's `.alt` line: centred plum600 text and a link.
class AuthAlt extends StatelessWidget {
  const AuthAlt({super.key, this.lead, required this.link, required this.onPressed});

  final String? lead;
  final String link;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (lead != null) Text(lead!, style: Theme.of(context).textTheme.bodyMedium!.copyWith(color: AppColors.textSecondary)),
          TextButton(
            style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 6)),
            onPressed: onPressed,
            child: Text(link),
          ),
        ],
      );
}

/// The demo's `.errtext`: error text on a soft red panel, announced when it appears.
class ErrorText extends StatelessWidget {
  const ErrorText(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
        liveRegion: true,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 10),
          decoration: const BoxDecoration(color: AppColors.errorContainer, borderRadius: BorderRadius.all(Radius.circular(AppSpacing.md))),
          child: Text(text, style: Theme.of(context).textTheme.labelMedium!.copyWith(fontSize: 13, height: 18 / 13, color: AppColors.error)),
        ),
      );
}

/// The demo's `.note-ok`: a white card for a done message.
class AuthNote extends StatelessWidget {
  const AuthNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
        liveRegion: true,
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: const BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.all(Radius.circular(AppRadius.card)), boxShadow: AppShadows.card),
          child: Text(text, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge!.copyWith(height: 22 / 16)),
        ),
      );
}

/// The `.illus` drawings (viewBox 160 × 130).
enum AuthArt { email, lock, shield }

class _ArtPainter extends CustomPainter {
  _ArtPainter(this.art);

  final AuthArt art;

  static final _flap = parseSvgPath('M18 50l62 40 62-40');
  static final _envTop = parseSvgPath('M38 40V22h84v18');
  static final _tick = parseSvgPath('M71 34l6 6 12-12');
  static final _petalA = parseSvgPath('M130 20c3-5 9-5 10 0-1 5-7 5-10 0z');
  static final _petalB = parseSvgPath('M20 26c3-5 9-5 10 0-1 5-7 5-10 0z');
  static final _shackle = parseSvgPath('M60 62V48a20 20 0 0 1 40 0v14');
  static final _petalC = parseSvgPath('M128 30c3-5 9-5 10 0-1 5-7 5-10 0z');
  static final _shield = parseSvgPath('M80 20l40 15v28c0 26-17 40-40 47-23-7-40-21-40-47V35z');
  static final _shine = parseSvgPath('M80 30l30 11v22c0 20-13 31-30 37z');
  static final _check = parseSvgPath('M64 66l11 11 21-22');

  static Paint _fill(Color c) => Paint()..color = c;
  static Paint _line(Color c, double w, {bool round = true}) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = round ? StrokeCap.round : StrokeCap.butt
    ..strokeJoin = round ? StrokeJoin.round : StrokeJoin.miter;
  static RRect _rr(double x, double y, double w, double h, double r) => RRect.fromLTRBR(x, y, x + w, y + h, Radius.circular(r));

  @override
  void paint(Canvas canvas, Size size) {
    final s = min(size.width / 160, size.height / 130);
    canvas
      ..translate((size.width - 160 * s) / 2, (size.height - 130 * s) / 2)
      ..scale(s);
    const white = AppColors.surface;
    switch (art) {
      case AuthArt.email:
        final env = _rr(18, 40, 124, 82, 10);
        canvas
          ..drawRRect(env, Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [AppArt.petalLight, AppArt.petal]).createShader(env.outerRect))
          ..drawPath(_flap, _line(white, 3, round: false))
          ..drawPath(_envTop, _fill(white.withValues(alpha: .9)))
          ..drawCircle(const Offset(80, 34), 20, _fill(AppColors.primary))
          ..drawPath(_tick, _line(white, 3.5))
          ..drawPath(_petalA, _fill(AppArt.petal))
          ..drawPath(_petalB, _fill(AppArt.petalPink));
      case AuthArt.lock:
        canvas
          ..drawCircle(const Offset(80, 70), 54, _fill(AppArt.blushDisc))
          ..drawPath(_shackle, _line(AppColors.primary, 9))
          ..drawRRect(_rr(46, 60, 68, 52, 12), _fill(AppColors.primary))
          ..drawCircle(const Offset(80, 82), 6, _fill(white))
          ..drawRRect(_rr(77.5, 84, 5, 13, 2.5), _fill(white))
          ..drawPath(_petalC, _fill(AppArt.petal));
      case AuthArt.shield:
        canvas
          ..drawCircle(const Offset(80, 68), 54, _fill(AppArt.blushDisc))
          ..drawPath(_shield, _fill(AppColors.primary))
          ..drawPath(_shine, _fill(white.withValues(alpha: .18)))
          ..drawPath(_check, _line(white, 6));
    }
  }

  @override
  bool shouldRepaint(_ArtPainter old) => old.art != art;
}
