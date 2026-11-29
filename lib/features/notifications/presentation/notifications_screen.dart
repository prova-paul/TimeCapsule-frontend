import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/theme/app_theme.dart';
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
                ListTile(
                  leading: Icon(n.read ? Icons.notifications_none_rounded : Icons.notifications_active_rounded),
                  title: Text(n.title ?? 'Untitled capsule', style: n.read ? text.bodyLarge : text.bodyLarge!.copyWith(fontWeight: FontWeight.w600)),
                  subtitle: Text(n.type.label),
                  trailing: n.openingDate == null ? null : Text(dates.formatFullDate(n.openingDate!), style: text.labelMedium),
                  onTap: () async {
                    await controller.markRead(n);
                    // shortcut: opens the editor's view until Capsule Details (#16) exists.
                    if (context.mounted) context.go('/capsules/${n.capsuleId}/edit');
                  },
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
