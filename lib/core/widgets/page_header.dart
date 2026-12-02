import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/app_theme.dart';
import 'app_icon.dart';

/// The demo's `.hdr` on inner pages: back arrow, serif title, optional trailing widget.
class PageHeader extends StatelessWidget {
  const PageHeader({super.key, required this.title, this.back = '/timeline', this.onBack, this.backLabel = 'Back to Home', this.trailing});

  final Widget title;

  /// Where the back arrow goes when [onBack] is not given; null hides the arrow.
  final String? back;
  final VoidCallback? onBack;
  final String backLabel;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.background.withValues(alpha: .88),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.sm, AppSpacing.sm, AppSpacing.md, AppSpacing.sm),
            child: Row(spacing: 6, children: [
              if (onBack != null || back != null)
                IconButton(
                  // The demo's 44 px `.icon-btn`.
                  constraints: const BoxConstraints.tightFor(width: 44, height: 44),
                  padding: EdgeInsets.zero,
                  style: const ButtonStyle(tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                  tooltip: backLabel,
                  onPressed: onBack ?? () => context.canPop() ? context.pop() : context.go(back!),
                  icon: const AppIcon(AppIcons.back, size: 22, color: AppColors.heading),
                ),
              Expanded(
                child: DefaultTextStyle.merge(
                  style: Theme.of(context).textTheme.titleLarge!.copyWith(fontSize: 21, height: 28 / 21),
                  child: Semantics(header: true, child: Align(alignment: Alignment.centerLeft, child: title)),
                ),
              ),
              ?trailing,
            ]),
          ),
        ),
      );
}

/// A label above its field (the demo's `.field`): 600 13/18 wine, 6 px gap.
class LabeledField extends StatelessWidget {
  const LabeledField({super.key, required this.label, required this.child, this.trailing});

  final String label;
  final Widget child;

  /// Sits at the end of the label row (Write with AI).
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        // With a button on the label row (Message + Write with AI) the demo leaves 20 px before the field.
        spacing: trailing == null ? 6 : 20,
        children: [
          if (trailing == null)
            ExcludeSemantics(child: Text(label, style: fieldLabelStyle))
          else
            // In the demo this label sits outside `.field > label`, so it reads as plain 16 px body text.
            Row(children: [Expanded(child: ExcludeSemantics(child: Text(label, style: fieldLabelStyle.copyWith(fontSize: 16, height: 24 / 16, fontWeight: FontWeight.w400, color: AppColors.text)))), trailing!]),
          child,
        ],
      );
}

/// A white card with the soft pink shadow (the demo's `.card`).
class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.padding = const EdgeInsets.all(AppSpacing.lg)});

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.card)),
          boxShadow: AppShadows.card,
        ),
        child: Padding(padding: padding, child: child),
      );
}
