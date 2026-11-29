enum NotificationType {
  sealed('Capsule sealed for you'),
  reminder7d('Opens in 7 days'),
  reminder1d('Opens tomorrow'),
  unlocked('Capsule unlocked');

  const NotificationType(this.label);
  final String label;
}

/// Type, title and Opening Date only; never content.
class NotificationItem {
  const NotificationItem({required this.id, required this.type, required this.capsuleId, this.title, this.openingDate, required this.read});

  final String id;
  final NotificationType type;
  final String capsuleId;
  final String? title;
  final DateTime? openingDate;
  final bool read;
}

class NotificationPage {
  const NotificationPage({required this.items, this.nextCursor});

  final List<NotificationItem> items;
  final String? nextCursor;
}

abstract interface class NotificationsRepository {
  /// 20 per page, newest first (G-5).
  Future<NotificationPage> page({String? cursor});
  Future<int> unreadCount();
  Future<void> markRead(String id);
}
