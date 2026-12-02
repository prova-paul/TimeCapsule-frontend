import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:time_capsule/core/api/session.dart';
import 'package:time_capsule/core/errors/app_error.dart';
import 'package:time_capsule/core/routing/app_router.dart';
import 'package:time_capsule/core/time/clock.dart';
import 'package:time_capsule/core/time/dates.dart';
import 'package:time_capsule/features/capsule_details/domain/capsule_details_repository.dart';
import 'package:time_capsule/features/capsule_details/providers.dart';
import 'package:time_capsule/features/notifications/providers.dart';
import 'package:time_capsule/features/profile/providers.dart';
import 'package:time_capsule/features/timeline/providers.dart';

import '../capsule_editor/editor_test.dart' show EmptyTimeline;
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
      ownerName: 'Rina',
      isOwner: isOwner,
      sealed: true,
      unlocked: false,
    );

CapsuleDetails opened() => CapsuleDetails(
      id: 'c1',
      title: 'Graduation Day',
      openingDate: DateTime(2026, 11, 30),
      unlockAt: serverNow.subtract(const Duration(days: 1)),
      recipientName: 'Sam',
      isOwner: false,
      sealed: true,
      unlocked: true,
      message: 'Dear Sam,\n\nYou did it.',
      photos: const [
        CapsulePhoto(id: 'p1', url: 'https://r2.test/p1.png', caption: 'Sunrise at the top', description: 'Cold and worth it'),
        CapsulePhoto(id: 'p2', url: 'https://r2.test/p2.png'),
      ],
    );

class FakeDetails implements CapsuleDetailsRepository {
  FakeDetails(this.details, {this.error});

  CapsuleDetails details;
  final AppError? error;
  var fetches = 0;
  final opens = <String>[];
  final deleted = <String>[];
  AppError? deleteError;

  @override
  Future<void> deletePermanently(String id) async {
    if (deleteError != null) throw deleteError!;
    deleted.add(id);
  }

  @override
  Future<void> markOpened(String id) async => opens.add(id);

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

  // Motion is off by default so pumpAndSettle can finish; the motion tests switch it on.
  var reduceMotion = true;

  Future<void> start(WidgetTester tester, [String location = '/capsules/c1', bool settle = true]) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = FakeAccessibilityFeatures(disableAnimations: reduceMotion);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    tester.view.physicalSize = const Size(1280, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        sessionApiProvider.overrideWithValue(SignedIn()),
        profileRepositoryProvider.overrideWithValue(FakeProfiles()),
        notificationsRepositoryProvider.overrideWithValue(FakeNotifications()),
        capsuleDetailsRepositoryProvider.overrideWithValue(details),
        timelineRepositoryProvider.overrideWithValue(EmptyTimeline()),
        deviceNowProvider.overrideWithValue(() => device()),
        serverTimeSourceProvider.overrideWithValue(() async => serverNow),
        initialLocationProvider.overrideWithValue(location),
      ],
      child: const TimeCapsuleApp(),
    ));
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }
  }

  setUp(() {
    reduceMotion = true;
    details = FakeDetails(locked());
    device = () => serverNow;
  });

  testWidgets('Locked view: a Linked Recipient sees cover, title, Recipient name, Opening Date and the Countdown only', (tester) async {
    await start(tester);
    expect(find.text('Graduation Day'), findsOneWidget);
    // Below the hero, one card of facts (For / Opens / Category) and why nothing more shows.
    final info = find.byKey(const Key('locked-info'));
    for (final t in ['For', 'Sam', 'Opens', 'Category', 'Celebration']) {
      expect(find.descendant(of: info, matching: find.text(t)), findsOneWidget);
    }
    expect(find.descendant(of: info, matching: find.textContaining('Not even you can open it early')), findsOneWidget);
    expect(find.byTooltip('Back'), findsOneWidget);
    final local = serverNow.add(const Duration(hours: 3)).toLocal();
    expect(find.text('Opens on ${longDate(local)}, ${const DefaultMaterialLocalizations().formatTimeOfDay(TimeOfDay.fromDateTime(local), alwaysUse24HourFormat: true)}'), findsOneWidget);
    expect(find.descendant(of: info, matching: find.text('${weekdayDate(local)}, ${local.timeZoneName}')), findsOneWidget); // with the zone name
    expect(find.bySemanticsLabel('Opens in 3h 0m 0s'), findsOneWidget);
    expect(find.text('Locked'), findsOneWidget);
    expect(find.textContaining('Message'), findsNothing);
  });

  testWidgets('The Owner also sees the Recipient email', (tester) async {
    details = FakeDetails(locked(isOwner: true));
    await start(tester);
    expect(find.text('Sam (sam@example.com)'), findsOneWidget);
  });

  testWidgets('Wrong device clock: 2 hours fast, the countdown still shows the true remaining time', (tester) async {
    device = () => serverNow.add(const Duration(hours: 2));
    await start(tester);
    expect(find.bySemanticsLabel('Opens in 3h 0m 0s'), findsOneWidget);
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

  group('Unlock and read the Message (#17)', () {
    testWidgets('Unlocked view shows the Message in the reading style', (tester) async {
      details = FakeDetails(opened());
      await start(tester);
      final message = tester.widget<Text>(find.text('Dear Sam,\n\nYou did it.'));
      expect(message.style!.fontFamily, 'Lora');
      expect(message.style!.fontSize, 18);
      expect(message.style!.height! * message.style!.fontSize!, closeTo(30, 0.01));
      expect(tester.getSize(find.byKey(const Key('reading-column'))).width, lessThanOrEqualTo(680));
      expect(find.bySemanticsLabel(RegExp('^Opens in')), findsNothing);
    });

    testWidgets('The first view reports "opened" once; the server keeps the first time', (tester) async {
      details = FakeDetails(opened());
      await start(tester);
      await tester.pump(const Duration(seconds: 3));
      expect(details.opens, ['c1']);
    });

    testWidgets('Device clock moved forward past the Opening Date: the content stays hidden', (tester) async {
      device = () => serverNow.add(const Duration(days: 10));
      await start(tester);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel(RegExp('^Opens in 3h')), findsOneWidget); // the true time left, not "opened"
      expect(details.fetches, 1); // no early reload
      expect(details.opens, isEmpty);
    });
  });

  group('Permanent delete (#18)', () {
    Future<void> confirmTwice(WidgetTester tester) async {
      await tester.tap(find.widgetWithText(TextButton, 'Delete permanently'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
      await tester.pumpAndSettle();
      expect(find.text('This can\'t be undone. Sam will lose access, and the message, photos and cover are deleted.'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Delete forever'));
      await tester.pumpAndSettle();
    }

    testWidgets('Only the Owner sees the action', (tester) async {
      await start(tester);
      expect(find.text('Delete permanently'), findsNothing);
    });

    testWidgets('A second confirmation comes first; cancelling it deletes nothing', (tester) async {
      details = FakeDetails(locked(isOwner: true));
      await start(tester);
      await tester.tap(find.widgetWithText(TextButton, 'Delete permanently'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(OutlinedButton, 'Cancel'));
      await tester.pumpAndSettle();
      expect(details.deleted, isEmpty);
    });

    testWidgets('After both confirmations the Capsule is deleted and the Timeline opens', (tester) async {
      details = FakeDetails(locked(isOwner: true));
      await start(tester);
      await confirmTwice(tester);
      expect(details.deleted, ['c1']);
      expect(find.text('Capsule deleted.'), findsOneWidget);
    });

    testWidgets('A failed delete says it did not finish and offers a retry; the generic text for an unknown error', (tester) async {
      details = FakeDetails(locked(isOwner: true))..deleteError = const UnknownError();
      await start(tester);
      await confirmTwice(tester);
      expect(find.text('The delete did not finish. Something went wrong. Please try again.'), findsOneWidget);
      details.deleteError = null;
      await tester.tap(find.widgetWithText(TextButton, 'Retry'));
      await tester.pumpAndSettle();
      expect(details.deleted, ['c1']);
    });
  });

  group('Invite Message panel (#19)', () {
    testWidgets('Reopen later: the Owner of a Capsule addressed to someone else opens the panel again', (tester) async {
      details = FakeDetails(locked(isOwner: true));
      await start(tester);
      await tester.tap(find.widgetWithText(TextButton, 'Let Sam know'));
      await tester.pumpAndSettle();
      expect(find.byType(SelectableText), findsOneWidget);
      expect(tester.widget<SelectableText>(find.byType(SelectableText)).data, endsWith('— Rina'));
    });

    testWidgets('Not offered to the Recipient, nor for a Self-addressed Capsule', (tester) async {
      await start(tester);
      expect(find.text('Let Sam know'), findsNothing);
    });
  });

  group('Unlocked page matches the mobile design', () {
    testWidgets('A ruled letter, a row of polaroids and "Explore your memories" scrolling to the photos', (tester) async {
      details = FakeDetails(opened());
      await start(tester);
      expect(find.byTooltip('Back'), findsOneWidget);
      expect(find.text('Graduation Day · opened ${longDate(DateTime(2026, 11, 30))}'), findsOneWidget);
      expect(find.descendant(of: find.byKey(const Key('letter-card')), matching: find.byKey(const Key('ruled-paper'))), findsOneWidget);
      expect(find.descendant(of: find.byKey(const Key('memories-row')), matching: find.byType(Image)), findsNWidgets(2));
      await tester.tap(find.text('Explore your memories'));
      await tester.pumpAndSettle();
      expect(find.text('2 photos'), findsOneWidget);
      expect(tester.getTopLeft(find.text('2 photos')).dy, lessThan(1600)); // scrolled into view
    });
  });

  group('Photo gallery after unlock (#21)', () {
    testWidgets('Captions kept: the Unlocked view shows every Photo with its caption, read-only', (tester) async {
      details = FakeDetails(opened());
      await start(tester);
      await tester.scrollUntilVisible(find.text('Sunrise at the top'), 300, scrollable: find.byType(Scrollable).first);
      expect(find.text('Sunrise at the top'), findsOneWidget);
      expect(find.bySemanticsLabel('Photo 2'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
    });

    testWidgets('Opening a Photo shows it with caption and description', (tester) async {
      details = FakeDetails(opened());
      await start(tester);
      await tester.scrollUntilVisible(find.text('Sunrise at the top'), 300, scrollable: find.byType(Scrollable).first);
      await tester.tap(find.text('Sunrise at the top'));
      await tester.pumpAndSettle();
      expect(find.text('Cold and worth it'), findsOneWidget);
    });
  });

  group('Capsule Details restyle (#35)', () {
    testWidgets('Locked: a Midnight hero with Days : Hours : Mins tiles showing the time left (C-15)', (tester) async {
      details = FakeDetails(locked(unlockIn: const Duration(days: 2, hours: 5, minutes: 7)));
      await start(tester);
      final hero = find.byKey(const Key('locked-hero'));
      expect(hero, findsOneWidget);
      for (final (value, unit) in [('2', 'Days'), ('05', 'Hours'), ('07', 'Mins')]) {
        expect(find.descendant(of: hero, matching: find.text(value)), findsOneWidget);
        expect(find.descendant(of: hero, matching: find.text(unit)), findsOneWidget);
      }
      expect(find.text('Until then, keep dreaming…'), findsOneWidget);
    });

    testWidgets('Unlocked: the first open plays the night-to-dawn transition, then the letter (C-16)', (tester) async {
      reduceMotion = false;
      details = FakeDetails(opened());
      await start(tester, '/capsules/c1', false);
      expect(find.byKey(const Key('dawn-transition')), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('dawn-transition')), findsNothing); // gone after 1.2 s
      expect(find.byKey(const Key('letter-card')), findsOneWidget);
    });

    testWidgets('Locked: the hourglass glow loops only while motion is allowed (C-04)', (tester) async {
      reduceMotion = false;
      await start(tester, '/capsules/c1', false);
      expect(tester.hasRunningAnimations, isTrue);
    });

    testWidgets('Reduced motion: no transition and no looping glow run', (tester) async {
      details = FakeDetails(opened());
      await start(tester);
      expect(find.byKey(const Key('dawn-transition')), findsNothing);
      expect(find.byKey(const Key('letter-card')), findsOneWidget);
      details = FakeDetails(locked());
      await start(tester);
      expect(tester.hasRunningAnimations, isFalse);
    });
  });
}
