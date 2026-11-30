import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:time_capsule/core/api/session.dart';
import 'package:time_capsule/core/errors/app_error.dart';
import 'package:time_capsule/core/routing/app_router.dart';
import 'package:time_capsule/core/time/clock.dart';
import 'package:time_capsule/features/capsule_details/domain/capsule_details_repository.dart';
import 'package:time_capsule/features/capsule_details/providers.dart';
import 'package:time_capsule/features/notifications/providers.dart';
import 'package:time_capsule/features/profile/providers.dart';
import 'package:time_capsule/main.dart';

import '../notifications/notifications_test.dart' show FakeNotifications, FakeProfiles, SignedIn;

final serverNow = DateTime.utc(2026, 12, 1, 12);

CapsuleDetails locked({bool isOwner = false, Duration unlockIn = const Duration(hours: 3)}) => CapsuleDetails(
      id: 'c1',
      title: 'Graduation Day',
      category: 'celebration',
      openingDate: DateTime(2026, 12, 2),
      unlockAt: serverNow.add(unlockIn),
      coverUrl: null,
      recipientName: 'Sam',
      recipientEmail: isOwner ? 'sam@example.com' : null,
      isOwner: isOwner,
      sealed: true,
      unlocked: false,
    );

class FakeDetails implements CapsuleDetailsRepository {
  FakeDetails(this.details, {this.error});

  CapsuleDetails details;
  final AppError? error;
  var fetches = 0;

  @override
  Future<CapsuleDetails> fetch(String id) async {
    fetches++;
    if (error != null) throw error!;
    return details;
  }
}

void main() {
  late FakeDetails details;
  DateTime Function() device = () => serverNow;

  Future<void> start(WidgetTester tester, [String location = '/capsules/c1']) async {
    tester.view.physicalSize = const Size(1280, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        sessionApiProvider.overrideWithValue(SignedIn()),
        profileRepositoryProvider.overrideWithValue(FakeProfiles()),
        notificationsRepositoryProvider.overrideWithValue(FakeNotifications()),
        capsuleDetailsRepositoryProvider.overrideWithValue(details),
        deviceNowProvider.overrideWithValue(() => device()),
        serverTimeSourceProvider.overrideWithValue(() async => serverNow),
        initialLocationProvider.overrideWithValue(location),
      ],
      child: const TimeCapsuleApp(),
    ));
    await tester.pumpAndSettle();
  }

  setUp(() {
    details = FakeDetails(locked());
    device = () => serverNow;
  });

  testWidgets('Locked view: a Linked Recipient sees cover, title, Recipient name, Opening Date and the Countdown only', (tester) async {
    await start(tester);
    expect(find.text('Graduation Day'), findsOneWidget);
    expect(find.text('For Sam'), findsOneWidget);
    final local = serverNow.add(const Duration(hours: 3)).toLocal();
    expect(find.textContaining('Opens on ${const DefaultMaterialLocalizations().formatFullDate(local)}'), findsOneWidget);
    expect(find.textContaining(local.timeZoneName), findsOneWidget); // local time with the zone name
    expect(find.text('Opens in 3h 0m 0s'), findsOneWidget);
    expect(find.text('Upcoming'), findsOneWidget); // within 30 days (ADR-0002)
    expect(find.textContaining('Message'), findsNothing);
  });

  testWidgets('The Owner also sees the Recipient email', (tester) async {
    details = FakeDetails(locked(isOwner: true));
    await start(tester);
    expect(find.text('For Sam (sam@example.com)'), findsOneWidget);
  });

  testWidgets('Wrong device clock: 2 hours fast, the countdown still shows the true remaining time', (tester) async {
    device = () => serverNow.add(const Duration(hours: 2));
    await start(tester);
    expect(find.text('Opens in 3h 0m 0s'), findsOneWidget);
  });

  testWidgets('At zero the view reloads and lets the server decide', (tester) async {
    details = FakeDetails(locked(unlockIn: const Duration(seconds: 1)));
    await start(tester);
    expect(details.fetches, 1);
    device = () => serverNow.add(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    expect(details.fetches, 2);
  });

  testWidgets('A Capsule you cannot see shows "Capsule not found"', (tester) async {
    details = FakeDetails(locked(), error: const NotFoundError());
    await start(tester);
    expect(find.text('Capsule not found'), findsOneWidget);
  });
}
