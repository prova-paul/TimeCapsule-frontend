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
