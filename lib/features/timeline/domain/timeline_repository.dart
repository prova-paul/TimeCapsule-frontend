/// Derived on the server from the database clock (ADR-0002); checked in this order.
enum DisplayStatus { draft, unlocked, upcoming, sealed }

enum CapsuleRole { created, received }

enum TimelineSort { soonest, recent }

enum TimelineView { grid, list }

/// One card's worth of metadata; never Message or Photo content.
class TimelineItem {
  const TimelineItem({
    required this.id,
    this.title,
    this.category,
    this.customLabel,
    this.openingDate,
    this.openingTime,
    this.unlockAt,
    this.coverUrl,
    required this.displayStatus,
    required this.role,
    this.senderName,
    this.readyToOpen = false,
    this.sealedAt,
  });

  final String id;
  final String? title;
  final String? category;
  final String? customLabel;
  final DateTime? openingDate;

  /// HH:MM; null = midnight (ADR-0017).
  final String? openingTime;
  final DateTime? unlockAt;
  final String? coverUrl;
  final DisplayStatus displayStatus;
  final CapsuleRole role;

  /// The Owner's name on a received Capsule.
  final String? senderName;

  /// Unlocked, I am its Recipient, and I have not opened it yet (the unlock animation's candidates).
  final bool readyToOpen;
  final DateTime? sealedAt;
}

/// Filters and sort sent to the server; null means "all".
class TimelineQuery {
  const TimelineQuery({this.status, this.category, this.role, this.sort = TimelineSort.soonest});

  final DisplayStatus? status;
  final String? category;
  final CapsuleRole? role;
  final TimelineSort sort;
}

class TimelinePage {
  const TimelinePage({required this.items, this.nextCursor, this.counts = const {}});

  final List<TimelineItem> items;
  final String? nextCursor;

  /// Per Display Status for the same Category and role filters, ignoring the status filter.
  final Map<DisplayStatus, int> counts;
}

abstract interface class TimelineRepository {
  /// 20 per page (spec: Filter, sort and paginate).
  Future<TimelinePage> page(TimelineQuery query, {String? cursor});
}

/// The list/grid and sort choices kept in browser storage (spec: View choices remembered).
class ViewPrefs {
  const ViewPrefs({this.view = TimelineView.grid, this.sort = TimelineSort.soonest});

  final TimelineView view;
  final TimelineSort sort;
}

abstract interface class ViewPrefsStore {
  ViewPrefs read();
  void write(ViewPrefs prefs);
}

/// Capsules whose unlock animation already played on this device (it plays once each).
abstract interface class UnlockSeenStore {
  bool seen(String id);
  void markSeen(String id);
}
