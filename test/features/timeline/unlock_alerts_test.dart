import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:time_capsule/core/api/session.dart';
import 'package:time_capsule/core/notifications/unlock_alerts.dart';
import 'package:time_capsule/features/timeline/domain/timeline_repository.dart';
import 'package:time_capsule/features/timeline/providers.dart';

import '../notifications/notifications_test.dart' show SignedIn;
import 'timeline_test.dart' show FakeTimeline;

/// Records what the app asks the phone to schedule.
class FakeAlerts implements UnlockAlerts {
  FakeAlerts({this.enabled = true});

  @override
  final bool enabled;
  List<UnlockAlert>? scheduled;
  var cleared = 0;

  @override
  Future<String?> init(void Function(String capsuleId) onTap) async => null;

  @override
  Future<void> replaceAll(List<UnlockAlert> alerts) async => scheduled = alerts;

  @override
  Future<void> clear() async => cleared++;
}

final now = DateTime.utc(2026, 12, 1, 12);

TimelineItem locked(String id, Duration unlockIn, {String? title, DisplayStatus status = DisplayStatus.sealed}) =>
    TimelineItem(id: id, title: title ?? id, unlockAt: now.add(unlockIn), displayStatus: status, role: CapsuleRole.received);

void main() {
  test('Alerts: future Unlock Moments only, soonest first, at most 40, untitled ones named', () {
    final picked = pickUnlockAlerts([
      locked('later', const Duration(days: 9)),
      locked('past', const Duration(minutes: -1), status: DisplayStatus.unlocked),
      locked('soon', const Duration(hours: 2)),
      TimelineItem(id: 'untitled', unlockAt: now.add(const Duration(days: 3)), displayStatus: DisplayStatus.upcoming, role: CapsuleRole.created),
      const TimelineItem(id: 'draft', displayStatus: DisplayStatus.draft, role: CapsuleRole.created),
    ], now);
    expect(picked.map((a) => a.capsuleId), ['soon', 'untitled', 'later']);
    expect(picked[1].title, 'Untitled capsule');
    expect(picked.first.at, now.add(const Duration(hours: 2)));

    final many = pickUnlockAlerts([for (var i = 0; i < 60; i++) locked('c$i', Duration(days: 60 - i))], now);
    expect(many, hasLength(40));
    expect(many.first.capsuleId, 'c59');
  });

  test('Sync asks for Upcoming and Sealed Capsules and schedules them; the web skips the fetch', () async {
    final timeline = FakeTimeline([locked('a', const Duration(days: 2), status: DisplayStatus.upcoming)]);
    final alerts = FakeAlerts();
    final c = ProviderContainer(overrides: [
      timelineRepositoryProvider.overrideWithValue(timeline),
      unlockAlertsProvider.overrideWithValue(alerts),
    ]);
    addTearDown(c.dispose);
    await c.read(syncUnlockAlertsProvider)();
    expect(timeline.queries.map((q) => q.$1.status).toSet(), {DisplayStatus.upcoming, DisplayStatus.sealed});
    expect(alerts.scheduled!.single.capsuleId, 'a'); // the fake serves it twice; scheduled once

    final web = ProviderContainer(overrides: [
      timelineRepositoryProvider.overrideWithValue(timeline..queries.clear()),
      unlockAlertsProvider.overrideWithValue(FakeAlerts(enabled: false)),
    ]);
    addTearDown(web.dispose);
    await web.read(syncUnlockAlertsProvider)();
    expect(timeline.queries, isEmpty);
  });

  test('Log out clears every scheduled alert, so the next person sees none', () async {
    final alerts = FakeAlerts();
    final c = ProviderContainer(overrides: [
      sessionApiProvider.overrideWithValue(SignedIn()),
      unlockAlertsProvider.overrideWithValue(alerts),
    ]);
    addTearDown(c.dispose);
    await c.read(sessionProvider.notifier).logout();
    expect(alerts.cleared, 1);
  });

  test('A tapped alert opens Home with that Capsule', () {
    expect(unlockPath('c 1'), '/timeline?unlocked=c+1');
  });
}
