import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:time_capsule/core/api/session.dart';
import 'package:time_capsule/core/errors/app_error.dart';
import 'package:time_capsule/core/files/image_picker.dart';
import 'package:time_capsule/core/routing/app_router.dart';
import 'package:time_capsule/core/time/browser_time_zone.dart';
import 'package:time_capsule/features/auth/domain/auth_repository.dart';
import 'package:time_capsule/features/auth/providers.dart';
import 'package:time_capsule/features/profile/domain/profile_repository.dart';
import 'package:time_capsule/features/profile/providers.dart';
import 'package:time_capsule/features/timeline/domain/timeline_repository.dart';
import 'package:time_capsule/features/timeline/providers.dart';
import 'package:time_capsule/main.dart';

class FakeAuth implements AuthRepository {
  final signUps = <List<String>>[];
  AppError? loginError;
  String? verified;

  @override
  Future<void> signUp({required String fullName, required String email, required String password, required String timeZone}) async =>
      signUps.add([fullName, email, password, timeZone]);

  @override
  Future<void> verify(String token) async => verified = token;

  String? forgotEmail;
  AppError? resetError;
  List<String>? resetWith;

  @override
  Future<void> forgotPassword(String email) async => forgotEmail = email;

  @override
  Future<void> resetPassword(String token, String password) async {
    if (resetError != null) throw resetError!;
    resetWith = [token, password];
  }

  @override
  Future<String> login(String email, String password) async {
    if (loginError != null) throw loginError!;
    return 'access';
  }
}

class FakeSessionApi implements SessionApi {
  String? refreshResult;
  var loggedOut = false;

  @override
  Future<String?> refresh() async => refreshResult;

  @override
  Future<void> logout() async => loggedOut = true;
}

class FakeProfiles implements ProfileRepository {
  @override
  Future<Profile> fetch() async => const Profile(fullName: 'Rina Das', email: 'rina@example.com', homeTimeZone: 'Asia/Dhaka', remindersEnabled: true);

  @override
  Future<Profile> update({String? fullName, bool? remindersEnabled, String? homeTimeZone}) => fetch();

  @override
  Future<String> changePassword(String currentPassword, String newPassword) async => 'access';

  @override
  Future<Profile> uploadAvatar(PickedImage image) => fetch();

  @override
  Future<List<String>> timeZones() async => const ['Asia/Dhaka', 'UTC'];
}

/// Empty Timeline so the signed-in home renders without the network.
class EmptyTimeline implements TimelineRepository {
  @override
  Future<TimelinePage> page(TimelineQuery query, {String? cursor}) async => const TimelinePage(items: []);
}

void main() {
  late FakeAuth auth;
  late FakeSessionApi session;

  Future<void> start(WidgetTester tester, {String location = '/', Size size = const Size(1280, 1600)}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        sessionApiProvider.overrideWithValue(session),
        timelineRepositoryProvider.overrideWithValue(EmptyTimeline()),
        profileRepositoryProvider.overrideWithValue(FakeProfiles()),
        browserTimeZoneProvider.overrideWithValue('Asia/Dhaka'),
        initialLocationProvider.overrideWithValue(location),
      ],
      child: const TimeCapsuleApp(),
    ));
    await tester.pumpAndSettle();
  }

  Future<void> fill(WidgetTester tester, String label, String text) => tester.enterText(find.widgetWithText(TextField, label), text);

  setUp(() {
    auth = FakeAuth();
    session = FakeSessionApi();
  });

  testWidgets('Weak password: inline error and sign-up does not proceed', (tester) async {
    await start(tester, location: '/sign-up');
    await fill(tester, 'Full name', 'Rina Das');
    await fill(tester, 'Email address', 'rina@example.com');
    await fill(tester, 'Password', 'abcdefgh');
    await tester.tap(find.widgetWithText(FilledButton, 'Sign up'));
    await tester.pumpAndSettle();

    expect(find.text('Use at least 8 characters, with a letter and a number.'), findsOneWidget);
    expect(auth.signUps, isEmpty);
  });

  testWidgets('Sign up sends the browser zone and shows "check your email"', (tester) async {
    await start(tester, location: '/sign-up');
    await fill(tester, 'Full name', 'Rina Das');
    await fill(tester, 'Email address', 'rina@example.com');
    await fill(tester, 'Password', 'secret123');
    await tester.tap(find.widgetWithText(FilledButton, 'Sign up'));
    await tester.pumpAndSettle();

    expect(auth.signUps.single, ['Rina Das', 'rina@example.com', 'secret123', 'Asia/Dhaka']);
    expect(find.textContaining('Check your email'), findsOneWidget);
  });

  testWidgets('Verify link: the token is sent and the user can log in', (tester) async {
    await start(tester, location: '/verify?token=abc');
    expect(auth.verified, 'abc');
    expect(find.textContaining('verified'), findsOneWidget);
  });

  for (final (error, text) in [
    (const InvalidCredentialsError(), 'Email or password is incorrect.'),
    (const EmailNotVerifiedError(), 'Please verify your email first. Check your inbox for the link.'),
    (const AuthRateLimitedError(), 'Too many attempts. Wait a few minutes and try again.'),
  ]) {
    testWidgets('Login error shows: $text', (tester) async {
      auth.loginError = error;
      await start(tester, location: '/login');
      await fill(tester, 'Email address', 'rina@example.com');
      await fill(tester, 'Password', 'secret123');
      await tester.tap(find.widgetWithText(FilledButton, 'Log in'));
      await tester.pumpAndSettle();
      expect(find.text(text), findsOneWidget);
    });
  }

  testWidgets('Login lands on the Timeline; Log out from Profile Settings ends the session', (tester) async {
    await start(tester, location: '/login');
    await fill(tester, 'Email address', 'rina@example.com');
    await fill(tester, 'Password', 'secret123');
    await tester.tap(find.widgetWithText(FilledButton, 'Log in'));
    await tester.pumpAndSettle();
    expect(find.text('Your capsules'), findsOneWidget); // the Timeline is the signed-in home (#14)
    await tester.tap(find.byTooltip('Profile settings'));
    await tester.pumpAndSettle();
    expect(find.text('rina@example.com'), findsWidgets); // Profile shows it in the header and the account card

    await tester.tap(find.widgetWithText(TextButton, 'Log out'));
    await tester.pumpAndSettle();
    expect(find.text('Are you sure you want to log out?'), findsOneWidget);
    await tester.tap(find.widgetWithText(OutlinedButton, 'Cancel'));
    await tester.pumpAndSettle();
    expect(session.loggedOut, isFalse); // Cancel keeps the session

    await tester.tap(find.widgetWithText(TextButton, 'Log out'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Log out'));
    await tester.pumpAndSettle();
    expect(session.loggedOut, isTrue);
    expect(find.widgetWithText(FilledButton, 'Log in'), findsOneWidget);
  });

  testWidgets('Refresh fails: a protected page lands on Log in', (tester) async {
    await start(tester, location: '/settings');
    expect(find.widgetWithText(FilledButton, 'Log in'), findsOneWidget);
  });

  testWidgets('A valid refresh cookie restores the session on load', (tester) async {
    session.refreshResult = 'access';
    await start(tester, location: '/settings');
    expect(find.text('Profile settings'), findsOneWidget);
  });

  testWidgets('Forgot password sends the link and says so without revealing the account', (tester) async {
    await start(tester, location: '/login');
    await tester.tap(find.widgetWithText(TextButton, 'Forgot password?'));
    await tester.pumpAndSettle();
    await fill(tester, 'Email address', 'rina@example.com');
    await tester.tap(find.widgetWithText(FilledButton, 'Send reset link'));
    await tester.pumpAndSettle();
    expect(auth.forgotEmail, 'rina@example.com');
    expect(find.textContaining('If an account exists'), findsOneWidget);
  });

  testWidgets('Reset link sets a new password, then Log in', (tester) async {
    await start(tester, location: '/reset-password?token=t1');
    await fill(tester, 'New password', 'newpass456');
    await tester.tap(find.widgetWithText(FilledButton, 'Set new password'));
    await tester.pumpAndSettle();
    expect(auth.resetWith, ['t1', 'newpass456']);
    expect(find.textContaining('Your password is changed'), findsOneWidget);
  });

  testWidgets('Expired reset link shows the approved text with a link to Forgot password', (tester) async {
    auth.resetError = const LinkExpiredError();
    await start(tester, location: '/reset-password?token=old');
    await fill(tester, 'New password', 'newpass456');
    await tester.tap(find.widgetWithText(FilledButton, 'Set new password'));
    await tester.pumpAndSettle();
    expect(find.text('This reset link has expired. Request a new one.'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Forgot password'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(FilledButton, 'Send reset link'), findsOneWidget);
  });

  group('Landing and auth restyle (#32)', () {
    testWidgets('Landing: the headline, then Create your account opens Sign up', (tester) async {
      await start(tester);
      expect(find.text('Your memories deserve a place\nin time.'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Create your account').first);
      await tester.pumpAndSettle();
      expect(find.widgetWithText(FilledButton, 'Sign up'), findsOneWidget);
    });

    testWidgets('Landing: Get started in the header opens Sign up', (tester) async {
      await start(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'Get started'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(FilledButton, 'Sign up'), findsOneWidget);
    });

    testWidgets('The logo on an auth page goes back to the landing page', (tester) async {
      await start(tester, location: '/login');
      await tester.tap(find.bySemanticsLabel('TimeCapsule home'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(FilledButton, 'Get started'), findsOneWidget);
    });

    for (final location in ['/', '/sign-up', '/check-email', '/login', '/forgot-password', '/reset-password?token=t1']) {
      testWidgets('$location lays out on a 375 px phone', (tester) async {
        await start(tester, location: location, size: const Size(375, 812));
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('Landing: "or Log in" under the call to action opens Log in', (tester) async {
      await start(tester);
      await tester.tap(find.byKey(const Key('or-log-in')));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(FilledButton, 'Log in'), findsOneWidget);
    });

    testWidgets('Eye toggle shows and hides the password (no confirm field, C-10)', (tester) async {
      await start(tester, location: '/sign-up');
      TextField password() => tester.widget<TextField>(find.widgetWithText(TextField, 'Password'));
      expect(password().obscureText, isTrue);
      await tester.tap(find.byTooltip('Show password'));
      await tester.pump();
      expect(password().obscureText, isFalse);
      await tester.tap(find.byTooltip('Hide password'));
      await tester.pump();
      expect(password().obscureText, isTrue);
      expect(find.widgetWithText(TextField, 'Confirm password'), findsNothing);
    });

    testWidgets('Check your email offers "Sign up again" (C-09)', (tester) async {
      await start(tester, location: '/check-email');
      await tester.tap(find.widgetWithText(TextButton, 'Sign up again'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(FilledButton, 'Sign up'), findsOneWidget);
    });
  });
}
