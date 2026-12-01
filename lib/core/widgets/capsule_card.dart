import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'status_badge.dart';
import 'user_avatar.dart';

/// Card shell for the Timeline; titles are always plain text.
class CapsuleCard extends StatelessWidget {
  const CapsuleCard({
    super.key,
    required this.title,
    required this.status,
    required this.metadata,
    this.cover,
    this.countdown,
    this.onTap,
    this.sender,
  });

  final String title;
  final BadgeStatus status;
  final String metadata;
  final Widget? cover;
  final Widget? countdown;
  final VoidCallback? onTap;

  /// Who sent a received Capsule ("From Rafi").
  final String? sender;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.all(Radius.circular(AppRadius.card)),
        boxShadow: AppShadows.card,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: const BorderRadius.all(Radius.circular(AppRadius.card)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Inset cover with its own rounded corners, as on the board.
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.sm, AppSpacing.sm, AppSpacing.sm, 0),
                child: ClipRRect(
                  borderRadius: const BorderRadius.all(Radius.circular(AppRadius.control)),
                  child: AspectRatio(aspectRatio: AppSizes.coverAspect, child: cover ?? const CoverPlaceholder()),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpacing.xs,
                  children: [
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [StatusBadge(status: status), ?countdown],
                    ),
                    Text(title, style: text.titleMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
                    Text(metadata, style: text.labelMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
                    if (sender case final sender?)
                      Row(spacing: AppSpacing.xs, children: [
                        UserAvatar(name: sender, radius: 9),
                        Flexible(child: Text('From $sender', style: text.labelMedium, maxLines: 1, overflow: TextOverflow.ellipsis)),
                      ]),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CoverPlaceholder extends StatelessWidget {
  const CoverPlaceholder({super.key});

  @override
  Widget build(BuildContext context) => const ColoredBox(
        color: AppColors.secondary,
        child: Center(child: ExcludeSemantics(child: Icon(Icons.image_rounded, color: AppColors.primaryStrong))),
      );
}
