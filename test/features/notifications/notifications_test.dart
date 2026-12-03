import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:time_capsule/core/api/session.dart';
import 'package:time_capsule/core/errors/app_error.dart';
import 'package:time_capsule/core/files/image_picker.dart';
import 'package:time_capsule/core/routing/app_router.dart';
import 'package:time_capsule/features/capsule_details/domain/capsule_details_repository.dart';
import 'package:time_capsule/features/capsule_details/providers.dart';
import 'package:time_capsule/features/capsule_editor/providers.dart';
import 'package:time_capsule/features/notifications/domain/notifications_repository.dart';
import 'package:time_capsule/features/notifications/providers.dart';
import 'package:time_capsule/features/profile/domain/profile_repository.dart';
import 'package:time_capsule/features/profile/providers.dart';
import 'package:time_capsule/main.dart';

class FakeNotifications implements NotificationsRepository {
  final items = [
    for (var i = 0; i < 3; i++)
      NotificationItem(id: 'n$i', type: NotificationType.values[i % 4], capsuleId: 'c$i', title: 'Capsule $i', openingDate: DateTime(2030, 1, i + 1), read: i == 2),
  ];
  final marked = <String>[];
  var pages = 0;

  @override
  Future<NotificationPage> page({String? cursor}) async {
    pages++;
    return cursor == null
        ? NotificationPage(items: items, nextCursor: 'more')
        : const NotificationPage(items: [NotificationItem(id: 'old', type: NotificationType.unlocked, capsuleId: 'c9', title: 'Old one', read: true)]);
  }

  @override
  Future<int> unreadCount() async => items.where((n) => !n.read && !marked.contains(n.id)).length;

  @override
  Future<void> markRead(String id) async => marked.add(id);
}

class SignedIn implements SessionApi {
  @override
  Future<String?> refresh() async => 'access';

  @override
  Future<void> logout() async {}
}

class FakeProfiles implements ProfileRepository {
  @override
  Future<Profile> fetch() async => const Profile(fullName: 'Rina', email: 'rina@example.com', homeTimeZone: 'UTC', remindersEnabled: true);
  @override
  Future<Profile> update({String? fullName, bool? remindersEnabled, String? homeTimeZone}) => fetch();
  @override
  Future<String> changePassword(String currentPassword, String newPassword) async => 'a';
  @override
  Future<Profile> uploadAvatar(PickedImage image) => fetch();
  @override
  Future<List<String>> timeZones() async => const ['UTC'];
}

class NoDrafts implements CapsuleEditorRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => Future<Never>.error(const NotFoundError());
}

/// Every Capsule is hidden, so opening one shows the same "Capsule not found".
class NoDetails implements CapsuleDetailsRepository {
  @override
  Future<CapsuleDetails> fetch(String id) => Future.error(const NotFoundError());

  @override
  Future<void> markOpened(String id) async {}

  @override
  Future<void> deletePermanently(String id) async {}
}

void main() {
  late FakeNotifications notes;

  Future<void> start(WidgetTester tester, String location) async {
    tester.view.physicalSize = const Size(1280, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        sessionApiProvider.overrideWithValue(SignedIn()),
        profileRepositoryProvider.overrideWithValue(FakeProfiles()),
        notificationsRepositoryProvider.overrideWithValue(notes),
        capsuleEditorRepositoryProvider.overrideWithValue(NoDrafts()),
        capsuleDetailsRepositoryProvider.overrideWithValue(NoDetails()),
        initialLocationProvider.overrideWithValue(location),
      ],
      child: const TimeCapsuleApp(),
    ));
    await tester.pumpAndSettle();
  }

  setUp(() => notes = FakeNotifications());

  testWidgets('The bell shows the unread count when the app opens', (tester) async {
    await start(tester, '/settings');
    expect(find.bySemanticsLabel('Notifications, 2 unread'), findsOneWidget);
    expect(find.text('2'), findsOneWidget); // on the bottom nav (the logo bar with the bell is Home only)
  });

  testWidgets('List item: type, title and Opening Date only, newest first as served', (tester) async {
    await start(tester, '/notifications');
    expect(find.text('Capsule sealed for you'), findsOneWidget);
    expect(find.text('Capsule 0'), findsOneWidget);
    expect(find.text('1 January 2030'), findsOneWidget);
    await tester.tap(find.widgetWithText(OutlinedButton, 'Load more'));
    await tester.pumpAndSettle();
    expect(find.text('Old one'), findsOneWidget);
  });

  testWidgets('Tap unread item: marked read, the count drops by one, and the Capsule opens', (tester) async {
    await start(tester, '/notifications');
    await tester.tap(find.text('Capsule 0'));
    await tester.pumpAndSettle();
    expect(notes.marked, ['n0']);
    expect(find.text('Capsule not found'), findsOneWidget);
    // Capsule pages have no nav; the count shows again back on Home.
    GoRouter.of(tester.element(find.text('Capsule not found'))).go('/timeline');
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Notifications, 1 unread'), findsWidgets);
  });

  testWidgets('Restyle (#36): a card per Notification with a type icon and an unread dot, no avatars', (tester) async {
    await start(tester, '/notifications');
    expect(find.byKey(const Key('unread-dot')), findsNWidgets(2));
    expect(find.descendant(of: find.byKey(const Key('notification-card')), matching: find.byType(CircleAvatar)), findsNothing);
    expect(find.byKey(const Key('notification-card')), findsNWidgets(3));
  });

  testWidgets('A big unread count stays a small pill (99+) on the bottom nav', (tester) async {
    notes.items.addAll([for (var i = 0; i < 120; i++) NotificationItem(id: 'x$i', type: NotificationType.sealed, capsuleId: 'x$i', title: 'X', read: false)]);
    await start(tester, '/settings');
    final pill = find.text('99+');
    expect(pill, findsOneWidget);
    expect(tester.getSize(find.ancestor(of: pill, matching: find.byType(Container)).first).width, lessThan(40));
  });
}
