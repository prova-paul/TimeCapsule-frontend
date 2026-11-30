import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/theme/app_theme.dart';
import '../domain/notifications_repository.dart';
import 'notifications_controllers.dart';

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(unreadCountProvider.notifier).refresh());
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final list = ref.watch(notificationsControllerProvider);
    final controller = ref.read(notificationsControllerProvider.notifier);
    final dates = MaterialLocalizations.of(context);
    return Scaffold(
      body: switch (list) {
        AsyncData(:final value) => ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              Semantics(header: true, child: Text('Notifications', style: text.headlineMedium)),
              if (value.items.isEmpty) const Padding(padding: EdgeInsets.only(top: AppSpacing.lg), child: Text('No notifications yet.')),
              for (final n in value.items)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm),
                  child: Material(
                    key: const Key('notification-card'),
                    color: AppColors.surface,
                    borderRadius: const BorderRadius.all(Radius.circular(AppRadius.card)),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.xs),
                      // Type icons, no avatars (C-22).
                      leading: CircleAvatarlessIcon(icon: switch (n.type) {
                        NotificationType.sealed => Icons.lock_rounded,
                        NotificationType.unlocked => Icons.lock_open_rounded,
                        _ => Icons.hourglass_bottom_rounded,
                      }),
                      title: Text(n.title ?? 'Untitled capsule', style: n.read ? text.bodyLarge : text.bodyLarge!.copyWith(fontWeight: FontWeight.w600)),
                      subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(n.type.label, style: text.labelLarge!.copyWith(color: n.read ? AppColors.textSecondary : AppColors.primaryStrong)),
                        if (n.openingDate case final d?) Text(dates.formatFullDate(d), style: text.labelMedium),
                      ]),
                      trailing: n.read
                          ? null
                          : const DecoratedBox(
                              key: Key('unread-dot'),
                              decoration: BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                              child: SizedBox.square(dimension: 10),
                            ),
                      onTap: () async {
                        await controller.markRead(n);
                        if (context.mounted) context.go('/capsules/${n.capsuleId}');
                      },
                    ),
                  ),
                ),
              if (value.nextCursor != null) Center(child: TextButton(onPressed: controller.loadMore, child: const Text('Load more'))),
            ],
          ),
        AsyncError(:final error) => Center(child: Text(messageFor(error))),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

/// A soft round icon for a Notification type.
class CircleAvatarlessIcon extends StatelessWidget {
  const CircleAvatarlessIcon({super.key, required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
        width: 44,
        height: 44,
        decoration: const BoxDecoration(color: AppColors.secondary, shape: BoxShape.circle),
        child: ExcludeSemantics(child: Icon(icon, size: AppSizes.iconDense, color: AppColors.primary)),
      );
}
