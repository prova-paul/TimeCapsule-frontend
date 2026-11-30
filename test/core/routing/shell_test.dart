import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:time_capsule/core/api/session.dart';
import 'package:time_capsule/core/routing/app_router.dart';
import 'package:time_capsule/features/capsule_editor/providers.dart';
import 'package:time_capsule/features/notifications/providers.dart';
import 'package:time_capsule/features/profile/providers.dart';
import 'package:time_capsule/features/timeline/providers.dart';
import 'package:time_capsule/main.dart';

import '../../features/capsule_editor/editor_test.dart' show EmptyTimeline;
import '../../features/notifications/notifications_test.dart' show FakeNotifications, FakeProfiles, NoDrafts, SignedIn;

void main() {
  Future<void> start(WidgetTester tester, Size size, [String location = '/timeline']) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        sessionApiProvider.overrideWithValue(SignedIn()),
        profileRepositoryProvider.overrideWithValue(FakeProfiles()),
        notificationsRepositoryProvider.overrideWithValue(FakeNotifications()),
        capsuleEditorRepositoryProvider.overrideWithValue(NoDrafts()),
        timelineRepositoryProvider.overrideWithValue(EmptyTimeline()),
        initialLocationProvider.overrideWithValue(location),
      ],
      child: const TimeCapsuleApp(),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('At 1024 px and up: a Midnight side rail with Home, Notifications (count) and Profile; Home is active', (tester) async {
    await start(tester, const Size(1280, 900));
    final rail = find.byKey(const Key('side-rail'));
    expect(rail, findsOneWidget);
    expect(find.byKey(const Key('bottom-nav')), findsNothing);
    for (final label in ['Home', 'Notifications', 'Profile']) {
      expect(find.descendant(of: rail, matching: find.text(label)), findsOneWidget);
    }
    expect(find.descendant(of: rail, matching: find.text('2')), findsOneWidget); // unread count
    expect(tester.getSemantics(find.descendant(of: rail, matching: find.text('Home'))), containsSemantics(isSelected: true));

    await tester.tap(find.descendant(of: rail, matching: find.text('Notifications')));
    await tester.pumpAndSettle();
    expect(find.text('Capsule sealed for you'), findsOneWidget);
  });

  testWidgets('Below 1024 px: a floating bottom nav whose + opens New capsule', (tester) async {
    await start(tester, const Size(390, 844));
    expect(find.byKey(const Key('side-rail')), findsNothing);
    final nav = find.byKey(const Key('bottom-nav'));
    expect(nav, findsOneWidget);
    for (final label in ['Timeline', 'Notifications', 'Profile']) {
      expect(find.descendant(of: nav, matching: find.text(label)), findsOneWidget);
    }
    await tester.tap(find.bySemanticsLabel('New capsule').last);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('bottom-nav')), findsNothing); // the editor hides it
  });
}
