import '../domain/timeline_repository.dart';
import 'view_prefs_native.dart' if (dart.library.js_interop) 'view_prefs_web.dart' as impl;

/// Native apps load saved prefs once before `runApp`; `localStorage` needs nothing.
Future<void> initViewPrefs() => impl.init();

/// Reads and writes two small keys in browser storage (phone: shared preferences).
class BrowserViewPrefsStore implements ViewPrefsStore {
  @override
  ViewPrefs read() {
    T pick<T extends Enum>(List<T> values, String key, T fallback) =>
        values.where((v) => v.name == impl.getItem(key)).firstOrNull ?? fallback;
    return ViewPrefs(
      view: pick(TimelineView.values, 'tc.timeline.view', TimelineView.grid),
      sort: pick(TimelineSort.values, 'tc.timeline.sort', TimelineSort.soonest),
    );
  }

  @override
  void write(ViewPrefs prefs) {
    impl.setItem('tc.timeline.view', prefs.view.name);
    impl.setItem('tc.timeline.sort', prefs.sort.name);
  }
}

/// Seen ids as one comma-separated key; the newest 200 are kept.
class BrowserUnlockSeenStore implements UnlockSeenStore {
  List<String> _ids() => impl.getItem('tc.unlock.seen')?.split(',') ?? const [];

  @override
  bool seen(String id) => _ids().contains(id);

  @override
  void markSeen(String id) {
    final ids = [..._ids().where((i) => i != id), id];
    impl.setItem('tc.unlock.seen', ids.skip((ids.length - 200).clamp(0, ids.length)).join(','));
  }
}
