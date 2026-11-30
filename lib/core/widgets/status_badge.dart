import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Status as the UI shows it: icon + text, never colour alone (TPRD §14.2).
enum BadgeStatus {
  draft('Draft', Icons.edit_rounded, AppColors.secondary, AppColors.text),
  sealed('Sealed', Icons.lock_rounded, AppColors.midnight, AppColors.surface),
  upcoming('Upcoming', Icons.hourglass_empty_rounded, AppColors.primary, AppColors.surface),
  unlocked('Unlocked', Icons.lock_open_rounded, AppColors.accent, AppColors.text);

  const BadgeStatus(this.label, this.icon, this.background, this.foreground);

  final String label;
  final IconData icon;
  final Color background;
  final Color foreground;
}

class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.status});

  final BadgeStatus status;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelSmall!.copyWith(color: status.foreground);
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: status.background,
        shape: StadiumBorder(
          side: status == BadgeStatus.draft ? const BorderSide(color: AppColors.divider) : BorderSide.none,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 10),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpacing.xs,
          children: [
            ExcludeSemantics(child: Icon(status.icon, size: AppSizes.iconDense, color: status.foreground)),
            Text(status.label, style: style),
          ],
        ),
      ),
    );
  }
}
