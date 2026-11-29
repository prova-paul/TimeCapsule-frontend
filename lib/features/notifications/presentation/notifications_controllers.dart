import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/notifications_repository.dart';
import '../providers.dart';

/// Loaded when the app opens and again when the Notifications screen opens.
class UnreadCountController extends AsyncNotifier<int> {
  @override
  Future<int> build() => ref.read(notificationsRepositoryProvider).unreadCount();

  Future<void> refresh() async => state = await AsyncValue.guard(() => ref.read(notificationsRepositoryProvider).unreadCount());
}

final unreadCountProvider = AsyncNotifierProvider<UnreadCountController, int>(UnreadCountController.new);

class NotificationList {
  const NotificationList(this.items, this.nextCursor);

  final List<NotificationItem> items;
  final String? nextCursor;
}

class NotificationsController extends AsyncNotifier<NotificationList> {
  @override
  Future<NotificationList> build() async {
    final page = await ref.read(notificationsRepositoryProvider).page();
    return NotificationList(page.items, page.nextCursor);
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (current?.nextCursor == null) return;
    final page = await ref.read(notificationsRepositoryProvider).page(cursor: current!.nextCursor);
    state = AsyncData(NotificationList([...current.items, ...page.items], page.nextCursor));
  }

  Future<void> markRead(NotificationItem item) async {
    if (item.read) return;
    await ref.read(notificationsRepositoryProvider).markRead(item.id);
    final current = state.value!;
    state = AsyncData(NotificationList([
      for (final n in current.items)
        n.id == item.id ? NotificationItem(id: n.id, type: n.type, capsuleId: n.capsuleId, title: n.title, openingDate: n.openingDate, read: true) : n,
    ], current.nextCursor));
    await ref.read(unreadCountProvider.notifier).refresh();
  }
}

final notificationsControllerProvider = AsyncNotifierProvider.autoDispose<NotificationsController, NotificationList>(NotificationsController.new);
