import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:time_capsule/core/api/session.dart';
import 'package:time_capsule/core/routing/app_router.dart';
import 'package:time_capsule/core/time/clock.dart';
import 'package:time_capsule/features/capsule_editor/providers.dart';
import 'package:time_capsule/features/notifications/providers.dart';
import 'package:time_capsule/features/profile/providers.dart';
import 'package:time_capsule/features/timeline/data/dio_timeline_repository.dart';
import 'package:time_capsule/features/timeline/domain/timeline_repository.dart';
import 'package:time_capsule/features/timeline/presentation/timeline_controllers.dart' show readyToOpenQuery;
import 'package:time_capsule/features/timeline/providers.dart';
import 'package:time_capsule/main.dart';

import '../notifications/notifications_test.dart' show FakeNotifications, FakeProfiles, NoDrafts, SignedIn;

TimelineItem draft(int i, {String? title, String? category = 'personal', String? customLabel, DateTime? openingDate, String? openingTime}) => TimelineItem(
      id: 'c$i',
      title: title ?? 'Draft $i',
      category: category,
      customLabel: customLabel,
      openingDate: openingDate,
      openingTime: openingTime,
      displayStatus: DisplayStatus.draft,
      role: CapsuleRole.created,
    );

class FakeTimeline implements TimelineRepository {
  FakeTimeline(this.items);

  final List<TimelineItem> items;
  final queries = <(TimelineQuery, String?)>[];

  /// What Home's list asked for, without the unlock animation's ready-to-open lookup.
  List<(TimelineQuery, String?)> get listQueries => queries.where((q) => !identical(q.$1, readyToOpenQuery)).toList();

  @override
  Future<TimelinePage> page(TimelineQuery query, {String? cursor}) async {
    queries.add((query, cursor));
    final start = cursor == null ? 0 : int.parse(cursor);
    final end = (start + 20).clamp(0, items.length);
    return TimelinePage(
      items: items.sublist(start, end),
      nextCursor: end < items.length ? '$end' : null,
      counts: {for (final st in DisplayStatus.values) st: items.where((i) => i.displayStatus == st).length},
    );
  }
}

/// The unlock animation already played for every Capsule, so these tests see plain Home.
class AllSeen implements UnlockSeenStore {
  @override
  bool seen(String id) => true;

  @override
  void markSeen(String id) {}
}

/// Stands in for browser storage; survives a rebuilt app like a reload does.
class MemoryPrefs implements ViewPrefsStore {
  ViewPrefs saved = const ViewPrefs();

  @override
  ViewPrefs read() => saved;

  @override
  void write(ViewPrefs prefs) => saved = prefs;
}

final now = DateTime.utc(2026, 12, 1, 12);

TimelineItem sealedItem(String title, DisplayStatus status, Duration unlockIn, {CapsuleRole role = CapsuleRole.created, String? sender}) => TimelineItem(
      id: title, title: title, category: 'personal', openingDate: now.add(unlockIn), unlockAt: now.add(unlockIn), displayStatus: status, role: role, senderName: sender);

void main() {
  late FakeTimeline timeline;
  late MemoryPrefs prefs;

  Future<void> start(WidgetTester tester, [String location = '/timeline']) async {
    tester.view.physicalSize = const Size(1280, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      key: UniqueKey(),
      overrides: [
        sessionApiProvider.overrideWithValue(SignedIn()),
        profileRepositoryProvider.overrideWithValue(FakeProfiles()),
        notificationsRepositoryProvider.overrideWithValue(FakeNotifications()),
        capsuleEditorRepositoryProvider.overrideWithValue(NoDrafts()),
        timelineRepositoryProvider.overrideWithValue(timeline),
        viewPrefsStoreProvider.overrideWithValue(prefs),
        unlockSeenStoreProvider.overrideWithValue(AllSeen()),
        clockProvider.overrideWith((ref) => Stream.value(now)),
        initialLocationProvider.overrideWithValue(location),
      ],
      child: const TimeCapsuleApp(),
    ));
    await tester.pumpAndSettle();
  }

  setUp(() {
    timeline = FakeTimeline([
      draft(1, title: 'Grad', category: 'other', customLabel: 'Graduation', openingDate: DateTime(2031, 6, 20)),
      draft(2, title: 'Birthday', category: 'celebration'),
    ]);
    prefs = MemoryPrefs();
  });

  testWidgets('After login the Owner lands on the Timeline and sees Drafts as cards', (tester) async {
    await start(tester, '/login');
    expect(find.text('Your capsules'), findsOneWidget);
    expect(find.text('Grad'), findsOneWidget);
    expect(find.text('Birthday'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('timeline-grid')), matching: find.text('Draft')), findsNWidgets(2)); // the badge on each card
  });

  testWidgets('Custom Label shown: Other with "Graduation" shows "Graduation" and the Opening Date', (tester) async {
    await start(tester);
    // Phone grid cards hide the category (as the demo does); list rows show it.
    await tester.tap(find.byTooltip('List view'));
    await tester.pumpAndSettle();
    expect(find.text('Graduation'), findsOneWidget);
    expect(find.text('Opens 20 Jun 2031'), findsOneWidget);
    expect(find.text('Celebration'), findsOneWidget);
    expect(find.text('No date yet'), findsOneWidget);
  });

  testWidgets('An Opening Time shows after the date on the card (ADR-0017)', (tester) async {
    timeline = FakeTimeline([draft(3, title: 'Morning', openingDate: DateTime(2031, 7, 1), openingTime: '09:37')]);
    await start(tester);
    expect(find.text('Opens 1 Jul 2031, 09:37'), findsOneWidget);
  });

  testWidgets('Sort, Category and role choices go to the server', (tester) async {
    await start(tester);
    expect(timeline.listQueries.last.$1.sort, TimelineSort.soonest);
    await tester.tap(find.text('Recent'));
    await tester.pumpAndSettle();
    expect(timeline.listQueries.last.$1.sort, TimelineSort.recent);

    // Category and role sit in the Filters sheet (mobile design).
    await tester.tap(find.text('Filters'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Other').last);
    await tester.pumpAndSettle();
    expect(timeline.listQueries.last.$1.category, 'other');
    await tester.tap(find.text('Received').last);
    await tester.pumpAndSettle();
    expect(timeline.listQueries.last.$1.role, CapsuleRole.received);
  });

  testWidgets('20 per page; scrolling to the end loads the next page', (tester) async {
    timeline = FakeTimeline([for (var i = 0; i < 25; i++) draft(i)]);
    await start(tester);
    expect(timeline.listQueries, hasLength(1));
    await tester.scrollUntilVisible(find.text('Draft 24'), 400, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    expect(timeline.listQueries.last.$2, '20');
    expect(find.text('Draft 24'), findsOneWidget);
  });

  testWidgets('Reload keeps list/grid and sort', (tester) async {
    await start(tester);
    await tester.tap(find.byTooltip('List view'));
    await tester.tap(find.text('Recent'));
    await tester.pumpAndSettle();

    await start(tester); // a rebuilt app with the same browser storage, like a reload
    expect(timeline.queries.last.$1.sort, TimelineSort.recent);
    expect(find.byKey(const Key('timeline-list')), findsOneWidget);
  });

  testWidgets('Empty Timeline invites the first capsule', (tester) async {
    timeline = FakeTimeline([]);
    await start(tester);
    expect(find.text('No capsules yet.'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Create your first capsule'), findsOneWidget);
  });

  group('Ready to open', () {
    test('Timeline JSON: readyToOpen and sealedAt; older servers send neither', () {
      final j = {'id': 'a', 'displayStatus': 'unlocked', 'role': 'received'};
      final old = timelineItemFromJson(j);
      expect((old.readyToOpen, old.sealedAt), (false, null));
      final item = timelineItemFromJson({...j, 'readyToOpen': true, 'sealedAt': '2025-12-03T10:00:00.000Z'});
      expect((item.readyToOpen, item.sealedAt), (true, DateTime.utc(2025, 12, 3, 10)));
    });

    testWidgets('An unlocked Capsule I have not opened says "Ready to open" instead of "Unlocked"', (tester) async {
      timeline = FakeTimeline([
        TimelineItem(id: 'r', title: 'Our first trip', displayStatus: DisplayStatus.unlocked, role: CapsuleRole.received, readyToOpen: true),
        sealedItem('Opened', DisplayStatus.unlocked, const Duration(days: -3)),
      ]);
      await start(tester, '/timeline?unlocked=none'); // a missing id plays nothing
      final cards = find.byKey(const Key('timeline-grid'));
      expect(find.descendant(of: cards, matching: find.text('Ready to open')), findsOneWidget);
      expect(find.descendant(of: cards, matching: find.text('Unlocked')), findsOneWidget); // the opened one
    });
  });

  group('Sealed states (#15)', () {
    testWidgets('Opens in 10 days: Upcoming badge and the Countdown; received Capsules show as received', (tester) async {
      timeline = FakeTimeline([
        sealedItem('Soon', DisplayStatus.upcoming, const Duration(days: 10)),
        sealedItem('For me from Sam', DisplayStatus.sealed, const Duration(days: 60), role: CapsuleRole.received, sender: 'Sam'),
        sealedItem('Opened', DisplayStatus.unlocked, const Duration(days: -3)),
      ]);
      await start(tester);
      final cards = find.byKey(const Key('timeline-grid'));
      expect(find.descendant(of: cards, matching: find.text('Upcoming')), findsOneWidget);
      expect(find.text('Opens in 10d 0h 0m'), findsOneWidget);
      expect(find.text('Opens in 60d 0h 0m'), findsOneWidget);
      expect(find.text('From Sam'), findsOneWidget);
      expect(find.descendant(of: cards, matching: find.text('Unlocked')), findsOneWidget);
      expect(find.textContaining('Opens in -'), findsNothing); // no countdown once unlocked
    });

    testWidgets('The status filter covers all four statuses, as pills with counts and "N of M"', (tester) async {
      await start(tester);
      for (final (key, n) in [('all', '2'), ('draft', '2'), ('sealed', '0'), ('upcoming', '0'), ('unlocked', '0')]) {
        expect(find.descendant(of: find.byKey(Key('status-pill-$key')), matching: find.text(n)), findsOneWidget);
      }
      expect(find.text('2 of 2'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('status-pill-unlocked'))); // the last pill starts off-screen, as in the demo
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('status-pill-unlocked')));
      await tester.pumpAndSettle();
      expect(timeline.queries.last.$1.status, DisplayStatus.unlocked);
    });
  });

  group('Timeline restyle (#33)', () {
    testWidgets('The hero banner\'s Create a capsule opens the editor', (tester) async {
      await start(tester);
      expect(find.text('Your memories deserve a place\nin time.'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Create a capsule'));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsWidgets); // the New capsule editor
    });

    testWidgets('Phones show two cards per row', (tester) async {
      timeline = FakeTimeline([for (var i = 0; i < 4; i++) draft(i)]);
      await start(tester);
      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpAndSettle();
      final first = tester.getTopLeft(find.text('Draft 0'));
      final second = tester.getTopLeft(find.text('Draft 1'));
      expect(second.dy, closeTo(first.dy, 1));
      expect(second.dx, greaterThan(first.dx));
    });
  });
}
