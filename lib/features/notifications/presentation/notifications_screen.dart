import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/time/dates.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/phone_column.dart';
import '../../../core/widgets/page_header.dart';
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
    final list = ref.watch(notificationsControllerProvider);
    final controller = ref.read(notificationsControllerProvider.notifier);
    return Scaffold(
      body: Column(
        children: [
          const PageHeader(title: Text('Notifications')),
          Expanded(
            child: switch (list) {
              AsyncData(:final value) => ListView(
                // Room for the floating bottom nav.
                padding: EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, bottomNavRoom(context)),
                children: [
                  if (value.items.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: AppSpacing.lg),
                      child: Text('No notifications yet.'),
                    ),
                  for (final (i, n) in value.items.indexed)
                    Padding(
                      padding: EdgeInsets.only(top: i == 0 ? 0 : AppSpacing.sm),
                      child: _NotificationCard(
                        n,
                        onTap: () async {
                          await controller.markRead(n);
                          if (context.mounted) context.go('/capsules/${n.capsuleId}');
                        },
                      ),
                    ),
                  if (value.nextCursor != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 14),
                      child: OutlinedButton(onPressed: controller.loadMore, child: const Text('Load more')),
                    ),
                ],
              ),
              AsyncError(:final error) => Center(child: Text(messageFor(error))),
              _ => const Center(child: CircularProgressIndicator()),
            },
          ),
        ],
      ),
    );
  }
}

/// The demo's `.nitem`: type icon, type line, title, Opening Date; unread ones end with a dot. No avatars (C-22).
class _NotificationCard extends StatelessWidget {
  const _NotificationCard(this.n, {required this.onTap});

  final NotificationItem n;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.all(Radius.circular(AppRadius.card));
    return AppCard(
      key: const Key('notification-card'),
      padding: EdgeInsets.zero,
      child: MergeSemantics(
        child: Semantics(
          button: true,
          // Transparent Material so the ink shows above the white card.
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: radius,
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  spacing: AppSpacing.md,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: const BoxDecoration(color: AppColors.secondary, shape: BoxShape.circle),
                      child: Center(
                        child: AppIcon(
                          switch (n.type) {
                            NotificationType.sealed => AppIcons.lock,
                            NotificationType.unlocked => AppIcons.unlock,
                            _ => AppIcons.hourglass,
                          },
                          size: 20,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            n.type.label,
                            style: TextStyle(
                              fontSize: 13,
                              height: 24 / 13, // inline in the demo: a 24 px line box
                              fontWeight: n.read ? FontWeight.w500 : FontWeight.w600,
                              color: n.read ? AppColors.textSecondary : AppColors.primaryStrong,
                            ),
                          ),
                          Text(
                            n.title ?? 'Untitled capsule',
                            style: const TextStyle(
                              fontFamily: AppFonts.serif,
                              fontSize: 15,
                              height: 20 / 15,
                              fontWeight: FontWeight.w500,
                              color: AppColors.heading,
                            ),
                          ),
                          if (n.openingDate case final d?)
                            Text(
                              longDate(d),
                              style: const TextStyle(fontSize: 12, height: 24 / 12, color: AppColors.textSecondary),
                            ),
                        ],
                      ),
                    ),
                    if (!n.read)
                      Semantics(
                        label: 'Unread',
                        child: const DecoratedBox(
                          key: Key('unread-dot'),
                          decoration: BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                          child: SizedBox.square(dimension: 9),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
