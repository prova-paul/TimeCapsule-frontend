import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'app_icon.dart';

/// Status as the UI shows it: icon + text, never colour alone (TPRD §14.2).
enum BadgeStatus {
  draft('Draft', AppIcons.edit, AppColors.surface, AppColors.primaryStrong),
  sealed('Sealed', AppIcons.lock, AppColors.midnight, AppColors.surface),
  upcoming('Upcoming', AppIcons.hourglass, AppColors.primary, AppColors.surface),
  unlocked('Unlocked', AppIcons.unlock, AppColors.accent, AppColors.heading);

  const BadgeStatus(this.label, this.icon, this.background, this.foreground);

  final String label;
  final AppIcons icon;
  final Color background;
  final Color foreground;
}

/// The demo's `.badge`: 11 px semibold pill with a 13 px outline icon.
class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.status, this.label, this.icon, this.dense = false, this.onCover = false, this.outlined = false});

  final BadgeStatus status;

  /// Overrides the status word and icon (the Locked view says "Locked" with a lock).
  final String? label;
  final AppIcons? icon;

  /// The smaller badge on two-column grid cards.
  final bool dense;

  /// Sits on a cover image: gets a soft shadow.
  final bool onCover;

  /// A rose200 ring (the editor header's Draft badge).
  final bool outlined;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: ShapeDecoration(
          color: status.background,
          shape: StadiumBorder(side: outlined ? const BorderSide(color: AppColors.rose200) : BorderSide.none),
          shadows: onCover ? AppShadows.badge : null,
        ),
        child: Padding(
          padding: dense ? const EdgeInsets.fromLTRB(6, 3, 8, 3) : const EdgeInsets.fromLTRB(8, 4, 10, 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: AppSpacing.xs,
            children: [
              AppIcon(icon ?? status.icon, size: 13, color: status.foreground),
              Text(label ?? status.label,
                  style: TextStyle(fontFamily: AppFonts.sans, fontSize: dense ? 10 : 11, height: 14 / 11, fontWeight: FontWeight.w600, letterSpacing: .1, color: status.foreground)),
            ],
          ),
        ),
      );
}
