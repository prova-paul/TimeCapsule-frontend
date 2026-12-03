import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/notifications/unlock_alerts.dart';
import '../../core/reporting/error_reporter.dart';
import 'data/dio_timeline_repository.dart';
import 'data/view_prefs_store.dart';
import 'domain/timeline_repository.dart';

final timelineRepositoryProvider = Provider<TimelineRepository>(
  (ref) => DioTimelineRepository(ref.read(dioProvider), report: ref.read(errorReporterProvider)?.report),
);

final viewPrefsStoreProvider = Provider<ViewPrefsStore>((ref) => BrowserViewPrefsStore());

final unlockSeenStoreProvider = Provider<UnlockSeenStore>((ref) => BrowserUnlockSeenStore());

/// Phone alerts for locked Capsules: future Unlock Moments, soonest first.
/// 40 stays under iOS's limit of 64 pending notifications.
List<UnlockAlert> pickUnlockAlerts(Iterable<TimelineItem> items, DateTime now) {
  final byId = {
    for (final i in items)
      if (i.unlockAt case final at? when at.isAfter(now) && i.displayStatus != DisplayStatus.draft)
        i.id: UnlockAlert(capsuleId: i.id, title: (i.title?.isNotEmpty ?? false) ? i.title! : 'Untitled capsule', at: at),
  };
  return (byId.values.toList()..sort((a, b) => a.at.compareTo(b.at))).take(40).toList();
}

/// Re-schedules the phone's unlock alerts (app start and resume). The soonest 20 of each locked status.
final syncUnlockAlertsProvider = Provider<Future<void> Function()>((ref) => () async {
      final alerts = ref.read(unlockAlertsProvider);
      if (!alerts.enabled) return;
      final repo = ref.read(timelineRepositoryProvider);
      final pages = await Future.wait([
        for (final status in [DisplayStatus.upcoming, DisplayStatus.sealed]) repo.page(TimelineQuery(status: status)),
      ]);
      await alerts.replaceAll(pickUnlockAlerts(pages.expand((p) => p.items), DateTime.now()));
    });
