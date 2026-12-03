import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/timeline_repository.dart';
import '../providers.dart';

/// List/grid and sort, restored from browser storage and saved on every change.
class ViewPrefsController extends Notifier<ViewPrefs> {
  @override
  ViewPrefs build() => ref.read(viewPrefsStoreProvider).read();

  void set({TimelineView? view, TimelineSort? sort}) {
    state = ViewPrefs(view: view ?? state.view, sort: sort ?? state.sort);
    ref.read(viewPrefsStoreProvider).write(state);
  }
}

final viewPrefsProvider = NotifierProvider<ViewPrefsController, ViewPrefs>(ViewPrefsController.new);

/// Status, Category and role filters; not remembered across reloads.
class TimelineFilters {
  const TimelineFilters({this.status, this.category, this.role});

  final DisplayStatus? status;
  final String? category;
  final CapsuleRole? role;

  bool get any => status != null || category != null || role != null;
}

class TimelineFiltersController extends Notifier<TimelineFilters> {
  @override
  TimelineFilters build() => const TimelineFilters();

  // Records with nulls let a filter be cleared back to "all".
  void setStatus(DisplayStatus? v) => state = TimelineFilters(status: v, category: state.category, role: state.role);
  void setCategory(String? v) => state = TimelineFilters(status: state.status, category: v, role: state.role);
  void setRole(CapsuleRole? v) => state = TimelineFilters(status: state.status, category: state.category, role: v);
  void clear() => state = const TimelineFilters();
}

final timelineFiltersProvider = NotifierProvider<TimelineFiltersController, TimelineFilters>(TimelineFiltersController.new);

class TimelineList {
  const TimelineList(this.items, this.nextCursor, [this.counts = const {}]);

  final List<TimelineItem> items;
  final String? nextCursor;
  final Map<DisplayStatus, int> counts;
}

class TimelineController extends AsyncNotifier<TimelineList> {
  var _loadingMore = false;

  TimelineQuery get _query {
    final f = ref.read(timelineFiltersProvider);
    return TimelineQuery(status: f.status, category: f.category, role: f.role, sort: ref.read(viewPrefsProvider).sort);
  }

  @override
  Future<TimelineList> build() async {
    ref.watch(timelineFiltersProvider);
    ref.watch(viewPrefsProvider.select((p) => p.sort));
    final page = await ref.read(timelineRepositoryProvider).page(_query);
    return TimelineList(page.items, page.nextCursor, page.counts);
  }

  /// Infinite scroll: one request at a time.
  Future<void> loadMore() async {
    final current = state.value;
    if (current?.nextCursor == null || _loadingMore) return;
    _loadingMore = true;
    try {
      final page = await ref.read(timelineRepositoryProvider).page(_query, cursor: current!.nextCursor);
      state = AsyncData(TimelineList([...current.items, ...page.items], page.nextCursor, page.counts));
    } finally {
      _loadingMore = false;
    }
  }
}

final timelineProvider = AsyncNotifierProvider.autoDispose<TimelineController, TimelineList>(TimelineController.new);

/// Unlocked Capsules I have not opened yet, newest first (the unlock animation's candidates).
/// shortcut: the newest 20 unlocked only; page further if people collect many unopened ones.
const readyToOpenQuery = TimelineQuery(status: DisplayStatus.unlocked, sort: TimelineSort.recent);

final readyCapsulesProvider = FutureProvider.autoDispose<List<TimelineItem>>((ref) async {
  final page = await ref.read(timelineRepositoryProvider).page(readyToOpenQuery);
  return page.items.where((i) => i.readyToOpen).toList();
});
