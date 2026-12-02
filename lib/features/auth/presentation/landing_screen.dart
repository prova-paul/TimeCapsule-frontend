import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/breakpoints.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/decor.dart';
import '../../../core/widgets/reveal.dart';

/// Landing (§6.2), the demo's `#s-welcome`: hero, three numbered steps, closing invitation. No Features/Pricing/FAQ (C-07).
class LandingScreen extends StatelessWidget {
  const LandingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= expandedMin;
    final text = Theme.of(context).textTheme;
    final align = wide ? TextAlign.start : TextAlign.center;

    final copy = Column(
      crossAxisAlignment: wide ? CrossAxisAlignment.start : CrossAxisAlignment.stretch,
      children: [
        Text.rich(
          const TextSpan(children: [
            TextSpan(text: 'Your memories deserve a place'),
            TextSpan(text: '\nin time.', style: TextStyle(color: AppColors.primary)),
          ]),
          textAlign: align,
          style: text.displaySmall!.copyWith(fontSize: wide ? 60 : 42, height: wide ? 1.08 : 46 / 42, letterSpacing: -1),
        ),
        const SizedBox(height: AppSpacing.lg),
        Align(
          alignment: wide ? AlignmentDirectional.centerStart : Alignment.center,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 270), // the demo's 30ch
            child: Text('Capture today, revisit tomorrow. Create your digital time capsule.', textAlign: align, style: text.bodyLarge),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        FilledButton.icon(
          style: AppButtonStyles.large,
          onPressed: () => context.go('/sign-up'),
          iconAlignment: IconAlignment.end,
          icon: const AppIcon(AppIcons.arrow, size: 18, color: AppColors.onPrimary),
          label: const Text('Create your account'),
        ),
        const SizedBox(height: AppSpacing.xs),
        Align(
          alignment: wide ? AlignmentDirectional.centerStart : Alignment.center,
          child: TextButton(
            key: const Key('or-log-in'),
            style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 6)),
            onPressed: () => context.go('/login'),
            child: Text.rich(TextSpan(children: [
              TextSpan(text: 'or ', style: text.bodyMedium!.copyWith(color: AppColors.textSecondary)),
              const TextSpan(text: 'Log in'),
            ])),
          ),
        ),
      ],
    );
    final photo = FractionallySizedBox(
      widthFactor: wide ? .7 : .76,
      child: const Stack(clipBehavior: Clip.none, children: [
        Polaroid(caption: 'A little piece of today,\nfor tomorrow.', child: SunsetScene()),
        Positioned(top: -56, right: -64, child: FlowerSpray(size: 150, mirror: true)),
        Positioned(bottom: -34, left: -66, child: FlowerSpray(size: 130)),
      ]),
    );

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: AppGradients.blush),
        child: SingleChildScrollView(
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: wide ? AppSizes.maxContentWidth : 520),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 10, AppSpacing.lg, 0),
                    child: Row(children: [
                      const BrandLogo(header: true),
                      const Spacer(),
                      FilledButton(style: AppButtonStyles.small, onPressed: () => context.go('/sign-up'), child: const Text('Get started')),
                    ]),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 28, 20, 0),
                    child: wide
                        ? Row(spacing: AppSpacing.xxxl, children: [
                            Expanded(child: Reveal(child: copy)),
                            Expanded(child: Center(child: Reveal(index: 3, child: photo))),
                          ])
                        : Column(children: [Reveal(child: copy), const SizedBox(height: 40), photo]),
                  ),
                  const SizedBox(height: AppSpacing.xxxl),
                  Semantics(
                    label: 'How it works',
                    container: true,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                      child: Wrap(spacing: AppSpacing.md, runSpacing: AppSpacing.md, alignment: WrapAlignment.center, children: [
                        for (final (i, (icon, title, body)) in const [
                          (AppIcons.edit, 'Write', 'A title, a category, your message and up to 30 photos. AI can help you start.'),
                          (AppIcons.lock, 'Seal', 'Choose who it is for and the day it opens. Once sealed, nobody can change it.'),
                          (AppIcons.bell, 'Open on the day', 'It unlocks at midnight on the date. Reminders come 7 days and 1 day before.'),
                        ].indexed)
                          ConstrainedBox(constraints: const BoxConstraints(maxWidth: 400), child: _Step(i + 1, icon, title, body)),
                      ]),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 40, 20, AppSpacing.xxxl),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 480),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          Text('Write the letter your future self will thank you for.',
                              textAlign: TextAlign.center, style: text.headlineMedium!.copyWith(fontSize: 26, height: 32 / 26)),
                          const SizedBox(height: 18),
                          FilledButton(onPressed: () => context.go('/sign-up'), child: const Text('Create your account')),
                          const SizedBox(height: AppSpacing.md),
                          Text('English only for now.', textAlign: TextAlign.center, style: helpTextStyle),
                        ]),
                      ),
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The demo's `.step`: a card with a numbered icon disc beside the title and text.
class _Step extends StatelessWidget {
  const _Step(this.number, this.icon, this.title, this.body);

  final int number;
  final AppIcons icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: const BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.all(Radius.circular(AppRadius.card)), boxShadow: AppShadows.card),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 14, children: [
        ExcludeSemantics(
          child: Stack(clipBehavior: Clip.none, children: [
            Container(
              width: 52,
              height: 52,
              alignment: Alignment.center,
              decoration: const BoxDecoration(color: AppColors.secondary, shape: BoxShape.circle),
              child: AppIcon(icon, color: AppColors.primary),
            ),
            Positioned(
              top: -4,
              right: -4,
              child: Container(
                width: 20,
                height: 20,
                alignment: Alignment.center,
                decoration: const BoxDecoration(gradient: AppGradients.rose, shape: BoxShape.circle),
                child: Text('$number', style: text.labelSmall!.copyWith(fontSize: 11, height: 1, fontWeight: FontWeight.w600, color: AppColors.onPrimary)),
              ),
            ),
          ]),
        ),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: AppSpacing.xs, children: [
            Text(title, semanticsLabel: 'Step $number: $title', style: text.titleLarge!.copyWith(fontSize: 18, height: 24 / 18)),
            Text(body, style: text.bodyMedium!.copyWith(color: AppColors.textSecondary)),
          ]),
        ),
      ]),
    );
  }
}
