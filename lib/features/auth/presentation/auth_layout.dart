import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/decor.dart';

/// The shared auth card on a blush page with corner flowers, as on the reference board.
class AuthLayout extends StatelessWidget {
  const AuthLayout({super.key, required this.title, required this.children, this.subtitle, this.icon});

  final String title;
  final String? subtitle;

  /// A soft illustration above the title (Check your email, Forgot, Reset).
  final IconData? icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: AppGradients.blush),
        child: Stack(children: [
          const Positioned(top: -20, right: -40, child: FlowerSpray(size: 200, mirror: true)),
          const Positioned(bottom: -30, left: -50, child: FlowerSpray(size: 180)),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: DecoratedBox(
                    decoration: const BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.all(Radius.circular(AppRadius.dialog)),
                      boxShadow: AppShadows.raised,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.xxl),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: AppSpacing.lg,
                        children: [
                          const Center(child: BrandLogo()),
                          if (icon != null)
                            Center(
                              child: Container(
                                width: 88,
                                height: 88,
                                decoration: const BoxDecoration(color: AppColors.secondary, shape: BoxShape.circle),
                                child: ExcludeSemantics(child: Icon(icon, size: 40, color: AppColors.primary)),
                              ),
                            ),
                          Semantics(header: true, child: Text(title, textAlign: TextAlign.center, style: text.headlineMedium)),
                          if (subtitle != null) Text(subtitle!, textAlign: TextAlign.center, style: text.bodyMedium!.copyWith(color: AppColors.textSecondary)),
                          ...children,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

class ErrorText extends StatelessWidget {
  const ErrorText(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
        liveRegion: true,
        child: Text(text, style: Theme.of(context).textTheme.bodyMedium!.copyWith(color: AppColors.error)),
      );
}
