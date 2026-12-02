import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:time_capsule/core/widgets/app_icon.dart';
import 'package:time_capsule/core/api/session.dart';
import 'package:time_capsule/core/routing/app_router.dart';
import 'package:time_capsule/features/capsule_editor/providers.dart';
import 'package:time_capsule/features/notifications/domain/notifications_repository.dart';
import 'package:time_capsule/features/notifications/providers.dart';
import 'package:time_capsule/features/profile/providers.dart';
import 'package:time_capsule/features/timeline/providers.dart';
import 'package:time_capsule/main.dart';

import '../../features/capsule_editor/editor_test.dart' show EmptyTimeline;
import '../../features/notifications/notifications_test.dart' show FakeNotifications, FakeProfiles, NoDrafts, SignedIn;

void main() {
  late FakeNotifications notifications;
  setUp(() => notifications = FakeNotifications());

  Future<void> start(WidgetTester tester, Size size, [String location = '/timeline']) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        sessionApiProvider.overrideWithValue(SignedIn()),
        profileRepositoryProvider.overrideWithValue(FakeProfiles()),
        notificationsRepositoryProvider.overrideWithValue(notifications),
        capsuleEditorRepositoryProvider.overrideWithValue(NoDrafts()),
        timelineRepositoryProvider.overrideWithValue(EmptyTimeline()),
        initialLocationProvider.overrideWithValue(location),
      ],
      child: const TimeCapsuleApp(),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('A wide window shows the mobile design: a centred phone-width column with the bottom nav, no side rail', (tester) async {
    await start(tester, const Size(1280, 900));
    expect(find.byKey(const Key('side-rail')), findsNothing);
    expect(tester.getSize(find.byKey(const Key('phone-column'))).width, 440);
    expect(tester.getCenter(find.byKey(const Key('phone-column'))).dx, 640);
    final nav = find.byKey(const Key('bottom-nav'));
    expect(nav, findsOneWidget);
    expect(tester.getSize(nav).width, lessThanOrEqualTo(440));
    expect(find.descendant(of: nav, matching: find.text('2')), findsOneWidget); // unread count

    await tester.tap(find.descendant(of: nav, matching: find.text('Notifications')));
    await tester.pumpAndSettle();
    expect(find.text('Capsule sealed for you'), findsOneWidget);
  });

  testWidgets('On a phone: a floating bottom nav whose + opens New capsule', (tester) async {
    await start(tester, const Size(390, 844));
    expect(find.byKey(const Key('side-rail')), findsNothing);
    final nav = find.byKey(const Key('bottom-nav'));
    expect(nav, findsOneWidget);
    expect(tester.getSize(nav).height, lessThan(100)); // floats over the page, never fills it
    expect(find.descendant(of: nav, matching: find.byWidgetPredicate((w) => w is AppIcon && w.icon == AppIcons.plus)), findsOneWidget);
    for (final label in ['Home', 'Notifications', 'Profile']) {
      expect(find.descendant(of: nav, matching: find.text(label)), findsOneWidget);
    }
    expect(find.descendant(of: nav, matching: find.byKey(const Key('nav-active-dot'))), findsOneWidget); // only Home
    // The top bar shows the user's initial in a rose avatar that opens Profile settings.
    final avatar = find.byKey(const Key('top-avatar'));
    expect(find.descendant(of: avatar, matching: find.text('R')), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('New capsule').last);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('bottom-nav')), findsNothing); // the editor hides it
  });

  group('On an Android phone with a system nav bar (48 px) the end of each tab page clears the floating nav', () {
    Future<void> phone(WidgetTester tester, String location) async {
      tester.view.padding = const FakeViewPadding(top: 24, bottom: 48);
      tester.platformDispatcher.textScaleFactorTestValue = 1.3; // phones often use larger text
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await start(tester, const Size(412, 915), location);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -3000));
      await tester.pumpAndSettle();
    }

    Finder button(String label) => find.ancestor(of: find.text(label), matching: find.byWidgetPredicate((w) => w is ButtonStyleButton)).first;
    double navTop(WidgetTester tester) => tester.getTopLeft(find.byKey(const Key('bottom-nav'))).dy;

    testWidgets('Profile: Log out can be reached', (tester) async {
      await phone(tester, '/settings');
      expect(tester.getRect(button('Log out')).bottom, lessThanOrEqualTo(navTop(tester)));
    });

    testWidgets('Home, no capsules: Create your first capsule can be reached', (tester) async {
      await phone(tester, '/timeline');
      expect(tester.getRect(button('Create your first capsule')).bottom, lessThanOrEqualTo(navTop(tester)));
    });
  });

  testWidgets('Back in the app (native resume): the unread count is fetched again', (tester) async {
    await start(tester, const Size(390, 844));
    final nav = find.byKey(const Key('bottom-nav'));
    expect(find.descendant(of: nav, matching: find.text('2')), findsOneWidget);

    notifications.items.add(const NotificationItem(id: 'n9', type: NotificationType.unlocked, capsuleId: 'c9', title: 'New', read: false));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(find.descendant(of: nav, matching: find.text('3')), findsOneWidget);
  });

  testWidgets('Android back on a page other than Home goes Home instead of closing the app', (tester) async {
    await start(tester, const Size(390, 844), '/settings');
    expect(find.text('Profile settings'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text('Profile settings'), findsNothing);
    expect(find.text('Your capsules'), findsOneWidget);
  });
}
