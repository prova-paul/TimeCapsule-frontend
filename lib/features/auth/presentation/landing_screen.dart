import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/breakpoints.dart';
import '../../../core/widgets/decor.dart';
import '../../../core/widgets/reveal.dart';

/// Landing (§6.2): hero, How it works, closing invitation. Nav has no Features/Pricing/FAQ (C-07).
class LandingScreen extends StatelessWidget {
  const LandingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= expandedMin;
    final pad = screenPaddingFor(width);
    final text = Theme.of(context).textTheme;

    final copy = Column(
      crossAxisAlignment: wide ? CrossAxisAlignment.start : CrossAxisAlignment.center,
      spacing: AppSpacing.xl,
      children: [
        Text.rich(
          const TextSpan(children: [
            TextSpan(text: 'Your memories deserve a place '),
            TextSpan(text: 'in time.', style: TextStyle(color: AppColors.primary)),
          ]),
          textAlign: wide ? TextAlign.start : TextAlign.center,
          style: text.displaySmall!.copyWith(fontSize: wide ? 60 : 40, height: 1.08, letterSpacing: -1),
        ),
        Text('Capture today, revisit tomorrow. Create your digital time capsule.',
            textAlign: wide ? TextAlign.start : TextAlign.center, style: text.bodyLarge!.copyWith(fontSize: 18, height: 28 / 18)),
        FilledButton.icon(
          onPressed: () => context.go('/sign-up'),
          iconAlignment: IconAlignment.end,
          icon: const Icon(Icons.arrow_forward_rounded),
          label: const Text('Create your account'),
        ),
        Align(
          alignment: wide ? Alignment.centerLeft : Alignment.center,
          child: TextButton(
            key: const Key('or-log-in'),
            onPressed: () => context.go('/login'),
            child: Text.rich(TextSpan(children: [
              TextSpan(text: 'or ', style: text.bodyMedium),
              const TextSpan(text: 'Log in'),
            ])),
          ),
        ),
      ],
    );
    final photo = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 380),
      child: Stack(clipBehavior: Clip.none, children: [
        const Polaroid(caption: 'A little piece of today, for tomorrow.', child: SunsetScene()),
        Positioned(top: -60, right: -70, child: FlowerSpray(size: wide ? 190 : 130, mirror: true)),
        Positioned(bottom: -30, left: -70, child: FlowerSpray(size: wide ? 170 : 120)),
      ]),
    );

    return Scaffold(
      body: SingleChildScrollView(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          DecoratedBox(
            decoration: const BoxDecoration(gradient: AppGradients.blush),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(pad, AppSpacing.md, pad, AppSpacing.xxxxl),
                child: Column(children: [
                  Row(children: [
                    const BrandLogo(header: true),
                    const Spacer(),
                    TextButton(onPressed: () => context.go('/login'), child: const Text('Log in')),
                    if (width >= compactMax) FilledButton(onPressed: () => context.go('/sign-up'), child: const Text('Get started')),
                  ]),
                  SizedBox(height: wide ? AppSpacing.xxxxl : AppSpacing.xxl),
                  if (wide)
                    Row(spacing: AppSpacing.xxxl, children: [Expanded(child: Reveal(child: copy)), Expanded(child: Center(child: Reveal(index: 3, child: photo)))])
                  else ...[
                    Reveal(child: copy),
                    const SizedBox(height: AppSpacing.xxxl),
                    Padding(padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxl), child: photo),
                  ],
                ]),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: pad, vertical: AppSpacing.xxxxl),
            child: Column(spacing: AppSpacing.xl, children: [
              Text('How it works', style: text.labelLarge!.copyWith(color: AppColors.primaryStrong)),
              Semantics(header: true, child: Text('Three steps from today to someday', textAlign: TextAlign.center, style: text.headlineMedium)),
              Wrap(spacing: AppSpacing.xl, runSpacing: AppSpacing.xl, alignment: WrapAlignment.center, children: const [
                _Step(Icons.edit_rounded, 'Write', 'A title, a category, your message and up to 30 photos. AI can help you start.'),
                _Step(Icons.lock_rounded, 'Seal', 'Choose who it is for and the day it opens. Once sealed, nobody can change it.'),
                _Step(Icons.notifications_rounded, 'Open on the day', 'It unlocks at midnight on the date. Reminders come 7 days and 1 day before.'),
              ]),
            ]),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(pad, 0, pad, AppSpacing.xxxxl),
            child: DecoratedBox(
              decoration: const BoxDecoration(gradient: AppGradients.blush, borderRadius: BorderRadius.all(Radius.circular(AppRadius.dialog))),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xxxl),
                child: Column(spacing: AppSpacing.lg, children: [
                  Text('Write the letter your future self will thank you for.', textAlign: TextAlign.center, style: text.headlineMedium),
                  Text('English only for now.', style: text.bodyMedium!.copyWith(color: AppColors.textSecondary)),
                  OutlinedButton(onPressed: () => context.go('/sign-up'), child: const Text('Start your first capsule')),
                ]),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step(this.icon, this.title, this.body);

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      width: 300,
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: const BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.all(Radius.circular(AppRadius.card)), boxShadow: AppShadows.card),
      child: Column(spacing: AppSpacing.md, children: [
        Container(
          width: 56,
          height: 56,
          decoration: const BoxDecoration(color: AppColors.secondary, shape: BoxShape.circle),
          child: ExcludeSemantics(child: Icon(icon, color: AppColors.primary)),
        ),
        Text(title, style: text.titleLarge),
        Text(body, textAlign: TextAlign.center, style: text.bodyMedium!.copyWith(color: AppColors.textSecondary)),
      ]),
    );
  }
}
