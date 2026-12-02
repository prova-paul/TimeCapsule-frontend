import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'app_icon.dart';

/// The demo's `.dialog`: icon circle, centred title and message, Cancel (secondary) beside the action.
/// Returns true only when the user confirms.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool destructive = false,
  AppIcons? icon,
}) async {
  final text = Theme.of(context).textTheme;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => Dialog(
      insetPadding: const EdgeInsets.all(AppSpacing.lg),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(shape: BoxShape.circle, color: destructive ? AppColors.errorContainer : AppColors.secondary),
              child: Center(child: AppIcon(icon ?? (destructive ? AppIcons.trash : AppIcons.lock), size: 26, color: destructive ? AppColors.error : AppColors.primary)),
            ),
            const SizedBox(height: AppSpacing.lg),
            Semantics(header: true, child: Text(title, textAlign: TextAlign.center, style: text.titleLarge)),
            const SizedBox(height: AppSpacing.sm),
            Text(message, textAlign: TextAlign.center, style: text.bodyLarge),
            const SizedBox(height: AppSpacing.xl),
            Wrap(alignment: WrapAlignment.center, spacing: AppSpacing.sm, runSpacing: AppSpacing.sm, children: [
              OutlinedButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
              FilledButton(
                style: destructive ? AppButtonStyles.destructive : null,
                onPressed: () => Navigator.pop(context, true),
                child: Text(confirmLabel),
              ),
            ]),
          ]),
        ),
      ),
    ),
  );
  return confirmed ?? false;
}
