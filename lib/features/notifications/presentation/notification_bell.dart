import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'notifications_controllers.dart';

class NotificationBell extends ConsumerWidget {
  const NotificationBell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(unreadCountProvider).value ?? 0;
    return Semantics(
      label: 'Notifications, $count unread',
      button: true,
      excludeSemantics: true,
      child: IconButton(
        onPressed: () => context.go('/notifications'),
        icon: Badge(label: Text('$count'), isLabelVisible: count > 0, child: const Icon(Icons.notifications_rounded)),
      ),
    );
  }
}
