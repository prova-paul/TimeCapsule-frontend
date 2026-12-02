import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:time_capsule/core/api/session.dart';
import 'dart:typed_data';

import 'package:time_capsule/core/errors/app_error.dart';
import 'package:time_capsule/core/files/image_picker.dart';
import 'package:time_capsule/core/routing/app_router.dart';
import 'package:time_capsule/core/time/browser_time_zone.dart';
import 'package:time_capsule/core/widgets/app_icon.dart';
import 'package:time_capsule/features/profile/domain/profile_repository.dart';
import 'package:time_capsule/features/profile/providers.dart';
import 'package:time_capsule/main.dart';

class FakeProfiles implements ProfileRepository {
  Profile profile = const Profile(fullName: 'Rina Das', email: 'rina@example.com', homeTimeZone: 'Asia/Dhaka', remindersEnabled: true);
  Map<String, Object?>? updated;
  AppError? passwordError;
  List<String>? passwordChange;

  @override
  Future<Profile> fetch() async => profile;

  @override
  Future<Profile> update({String? fullName, bool? remindersEnabled, String? homeTimeZone}) async {
    updated = {'fullName': fullName, 'remindersEnabled': remindersEnabled, 'homeTimeZone': homeTimeZone};
    return profile = Profile(
      fullName: fullName ?? profile.fullName,
      email: profile.email,
      homeTimeZone: homeTimeZone ?? profile.homeTimeZone,
      remindersEnabled: remindersEnabled ?? profile.remindersEnabled,
    );
  }

  @override
  Future<String> changePassword(String currentPassword, String newPassword) async {
    if (passwordError != null) throw passwordError!;
    passwordChange = [currentPassword, newPassword];
    return 'new-access';
  }

  final avatars = <String>[];

  @override
  Future<Profile> uploadAvatar(PickedImage image) async {
    avatars.add(image.mimeType);
    return profile = Profile(
      fullName: profile.fullName,
      email: profile.email,
      homeTimeZone: profile.homeTimeZone,
      remindersEnabled: profile.remindersEnabled,
      avatarUrl: 'https://r2.test/avatars/u1/avatar.png',
    );
  }

  @override
  Future<List<String>> timeZones() async => const ['America/New_York', 'Asia/Dhaka', 'Europe/Lisbon', 'Europe/London', 'UTC'];
}

class SignedIn implements SessionApi {
  @override
  Future<String?> refresh() async => 'access';

  @override
  Future<void> logout() async {}
}

/// A field by its accessible name (the visible label sits above it).
Finder field(String label) =>
    find.descendant(of: find.byWidgetPredicate((w) => w is Semantics && w.properties.label == label), matching: find.byType(TextField));

void main() {
  late FakeProfiles profiles;
  PickedImage? picked;

  Future<void> start(WidgetTester tester, {String browserZone = 'Asia/Dhaka'}) async {
    tester.view.physicalSize = const Size(1280, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        sessionApiProvider.overrideWithValue(SignedIn()),
        profileRepositoryProvider.overrideWithValue(profiles),
        imagePickerProvider.overrideWithValue(() async => picked),
        browserTimeZoneProvider.overrideWithValue(browserZone),
        initialLocationProvider.overrideWithValue('/settings'),
      ],
      child: const TimeCapsuleApp(),
    ));
    await tester.pumpAndSettle();
  }

  setUp(() => profiles = FakeProfiles());

  testWidgets('Email is not editable', (tester) async {
    await start(tester);
    expect(find.text('rina@example.com'), findsNWidgets(2)); // under the avatar and in the card
    expect(find.widgetWithText(TextField, 'rina@example.com'), findsNothing);
  });

  testWidgets('Turn Reminders off and rename, then save', (tester) async {
    await start(tester);
    await tester.enterText(field('Full name'), 'Rina D.');
    await tester.tap(find.text('Reminders'));
    await tester.tap(find.widgetWithText(FilledButton, 'Save changes'));
    await tester.pumpAndSettle();
    expect(profiles.updated, {'fullName': 'Rina D.', 'remindersEnabled': false, 'homeTimeZone': 'Asia/Dhaka'});
  });

  testWidgets('Searchable IANA Home Time Zone picker', (tester) async {
    await start(tester);
    await tester.tap(find.text('Asia/Dhaka'));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.byWidgetPredicate((w) => w is AppIcon && w.icon == AppIcons.check), findsOneWidget); // the current zone
    await tester.enterText(find.widgetWithText(TextField, 'Search time zones'), 'lond');
    await tester.pumpAndSettle();
    expect(find.text('Europe/Lisbon'), findsNothing);
    await tester.tap(find.text('Europe/London'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Save changes'));
    await tester.pumpAndSettle();
    expect(profiles.updated!['homeTimeZone'], 'Europe/London');
  });

  testWidgets('Password change: same and weak passwords show the approved texts', (tester) async {
    await start(tester);
    await tester.tap(find.text('Change password'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget); // C-18: a dialog, not an inline form
    await tester.enterText(field('Current password'), 'secret123');
    await tester.enterText(field('New password'), 'abcdefgh');
    await tester.tap(find.widgetWithText(FilledButton, 'Change password'));
    await tester.pumpAndSettle();
    expect(find.text('Use at least 8 characters, with a letter and a number.'), findsOneWidget);

    profiles.passwordError = const ValidationError('SAME_PASSWORD', ['password']);
    await tester.enterText(field('New password'), 'secret123');
    await tester.tap(find.widgetWithText(FilledButton, 'Change password'));
    await tester.pumpAndSettle();
    expect(find.text('Choose a password different from your current one.'), findsOneWidget);

    profiles.passwordError = null;
    await tester.enterText(field('New password'), 'newpass456');
    await tester.tap(find.widgetWithText(FilledButton, 'Change password'));
    await tester.pumpAndSettle();
    expect(profiles.passwordChange, ['secret123', 'newpass456']);
    expect(find.byType(AlertDialog), findsNothing); // closed on success
    expect(find.text('Password changed.'), findsOneWidget); // the result shows on the page
  });

  testWidgets('Travelling user: the prompt offers the device zone', (tester) async {
    await start(tester, browserZone: 'Europe/London');
    expect(find.text('Your device is in Europe/London. Update your time zone?'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Update'));
    await tester.pumpAndSettle();
    expect(profiles.updated, {'fullName': null, 'remindersEnabled': null, 'homeTimeZone': 'Europe/London'});
    expect(find.textContaining('Your device is in'), findsNothing);
  });

  testWidgets('No prompt when the zones match', (tester) async {
    await start(tester);
    expect(find.textContaining('Your device is in'), findsNothing);
  });

  testWidgets('Upload a profile photo from Profile Settings', (tester) async {
    picked = PickedImage(name: 'me.png', bytes: Uint8List(100), mimeType: 'image/png');
    await start(tester);
    await tester.tap(find.byTooltip('Change photo'));
    await tester.pumpAndSettle();
    expect(profiles.avatars, ['image/png']);
    final avatar = tester.widget<CircleAvatar>(find.descendant(of: find.byKey(const Key('profile-avatar')), matching: find.byType(CircleAvatar)));
    expect((avatar.foregroundImage as NetworkImage).url, 'https://r2.test/avatars/u1/avatar.png');
  });

  testWidgets('A GIF profile photo is refused with its reason', (tester) async {
    picked = PickedImage(name: 'me.gif', bytes: Uint8List(100), mimeType: 'image/gif');
    await start(tester);
    await tester.tap(find.byTooltip('Change photo'));
    await tester.pumpAndSettle();
    expect(find.text('Not JPG, PNG or WebP'), findsOneWidget);
    expect(profiles.avatars, isEmpty);
  });

  testWidgets('Settings sit in one card of icon rows: Reminders, Home time zone, Change password', (tester) async {
    await start(tester);
    final card = find.byKey(const Key('settings-card'));
    for (final label in ['Reminders', 'Home time zone', 'Change password']) {
      expect(find.descendant(of: card, matching: find.text(label)), findsOneWidget);
    }
    for (final icon in [AppIcons.bell, AppIcons.globe, AppIcons.lock]) {
      expect(find.descendant(of: card, matching: find.byWidgetPredicate((w) => w is AppIcon && w.icon == icon)), findsOneWidget);
    }
  });
}
