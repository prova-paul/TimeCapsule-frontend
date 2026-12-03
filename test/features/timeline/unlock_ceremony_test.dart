import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:time_capsule/core/api/session.dart';
import 'package:time_capsule/core/routing/app_router.dart';
import 'package:time_capsule/core/time/clock.dart';
import 'package:time_capsule/features/capsule_details/providers.dart';
import 'package:time_capsule/features/capsule_editor/providers.dart';
import 'package:time_capsule/features/notifications/providers.dart';
import 'package:time_capsule/features/profile/providers.dart';
import 'package:time_capsule/features/timeline/domain/timeline_repository.dart';
import 'package:time_capsule/features/timeline/providers.dart';
import 'package:time_capsule/main.dart';

import '../notifications/notifications_test.dart' show FakeNotifications, FakeProfiles, NoDetails, NoDrafts, SignedIn;
import 'timeline_test.dart' show FakeTimeline, MemoryPrefs;

class MemorySeen implements UnlockSeenStore {
  final ids = <String>{};

  @override
  bool seen(String id) => ids.contains(id);

  @override
  void markSeen(String id) => ids.add(id);
}

final trip = TimelineItem(
  id: 'trip',
  title: 'Our first trip',
  displayStatus: DisplayStatus.unlocked,
  role: CapsuleRole.received,
  readyToOpen: true,
  sealedAt: DateTime(2025, 12, 3, 10),
);

void main() {
  late MemorySeen seen;
  late GoRouter router;

  setUp(() => seen = MemorySeen());

  Future<void> start(WidgetTester tester, String location, {bool reduceMotion = false}) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.accessibilityFeaturesTestValue = FakeAccessibilityFeatures(disableAnimations: reduceMotion);
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(ProviderScope(
      key: UniqueKey(),
      overrides: [
        sessionApiProvider.overrideWithValue(SignedIn()),
        profileRepositoryProvider.overrideWithValue(FakeProfiles()),
        notificationsRepositoryProvider.overrideWithValue(FakeNotifications()),
        capsuleEditorRepositoryProvider.overrideWithValue(NoDrafts()),
        capsuleDetailsRepositoryProvider.overrideWithValue(NoDetails()),
        timelineRepositoryProvider.overrideWithValue(FakeTimeline([trip])),
        viewPrefsStoreProvider.overrideWithValue(MemoryPrefs()),
        unlockSeenStoreProvider.overrideWithValue(seen),
        clockProvider.overrideWith((ref) => Stream.value(DateTime.utc(2026, 12, 1))),
        initialLocationProvider.overrideWithValue(location),
      ],
      child: const TimeCapsuleApp(),
    ));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 50)); // session, Timeline and ready list load
    }
    router = GoRouter.of(tester.element(find.byType(Scaffold).first));
  }

  final ready = find.text('Your capsule is ready!');

  testWidgets('A tapped alert opens Home: the envelope opens in stages, then asks', (tester) async {
    await start(tester, '/timeline?unlocked=trip');
    expect(find.byKey(const Key('unlock-ceremony')), findsOneWidget);
    expect(find.text('Our first trip'), findsWidgets);
    expect(find.text('Sealed on 3 Dec 2025'), findsOneWidget);
    expect(ready, findsNothing);

    await tester.pump(const Duration(milliseconds: 1200));
    expect(find.text('Sealed on 3 Dec 2025…\nopening now'), findsOneWidget);

    await tester.pump(const Duration(seconds: 4));
    expect(ready, findsOneWidget);
    expect(find.text('Would you like to open it?'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Yes, Open Capsule'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Maybe Later'), findsOneWidget);
  });

  testWidgets('Yes, Open Capsule: a last reveal, then the Capsule opens (without its own dawn intro)', (tester) async {
    await start(tester, '/timeline?unlocked=trip');
    await tester.pump(const Duration(seconds: 5));
    await tester.tap(find.text('Yes, Open Capsule'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byKey(const Key('unlock-final')), findsOneWidget); // the polaroid on pink
    await tester.pump(const Duration(seconds: 2));
    expect(router.routerDelegate.currentConfiguration.uri.toString(), '/capsules/trip?from=unlock');
    expect(seen.seen('trip'), isTrue);
  });

  testWidgets('Maybe Later keeps it closed: back on Home, the card says Ready to open', (tester) async {
    await start(tester, '/timeline?unlocked=trip');
    await tester.pump(const Duration(seconds: 5));
    await tester.tap(find.text('Maybe Later'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const Key('unlock-ceremony')), findsNothing);
    expect(find.text('Ready to open'), findsOneWidget);
    expect(router.routerDelegate.currentConfiguration.uri.path, '/timeline');
    expect(seen.seen('trip'), isTrue);
  });

  testWidgets('Without an alert, Home plays it once for an unopened Capsule; never again after', (tester) async {
    await start(tester, '/timeline');
    expect(find.byKey(const Key('unlock-ceremony')), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.tap(find.text('Maybe Later'));
    await tester.pump(const Duration(milliseconds: 500));

    await start(tester, '/timeline');
    await tester.pump(const Duration(seconds: 5));
    expect(find.byKey(const Key('unlock-ceremony')), findsNothing);
  });

  testWidgets('A tap skips to the question', (tester) async {
    await start(tester, '/timeline?unlocked=trip');
    await tester.tap(find.byKey(const Key('unlock-ceremony')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(ready, findsOneWidget);
  });

  testWidgets('Reduced motion: the opened envelope and the question at once; Yes opens straight away', (tester) async {
    await start(tester, '/timeline?unlocked=trip', reduceMotion: true);
    expect(ready, findsOneWidget);
    await tester.tap(find.text('Yes, Open Capsule'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    expect(router.routerDelegate.currentConfiguration.uri.toString(), '/capsules/trip?from=unlock');
  });
}
