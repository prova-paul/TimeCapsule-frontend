import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:time_capsule/core/api/session.dart';
import 'package:time_capsule/main.dart';

/// The session check is still running (e.g. the free Render service is waking up).
class _Waiting implements SessionApi {
  final pending = Completer<String?>();

  @override
  Future<String?> refresh() => pending.future;

  @override
  Future<void> logout() async {}
}

/// C-06 on phones (default start, no URL): while the app checks the session it shows the demo's splash, but only after
/// 400 ms, so a fast start never flashes it. Phones have no HTML splash, so this is the one they see.
void main() {
  testWidgets('a slow start shows the splash after 400 ms; a fast one never does', (tester) async {
    final session = _Waiting();
    await tester.pumpWidget(ProviderScope(overrides: [sessionApiProvider.overrideWithValue(session)], child: const TimeCapsuleApp()));
    await tester.pump();

    double opacity() => tester.widget<AnimatedOpacity>(find.byKey(const Key('splash'))).opacity;
    expect(find.bySemanticsLabel('Loading TimeCapsule'), findsOneWidget);
    expect(opacity(), 0);

    await tester.pump(const Duration(milliseconds: 450));
    expect(opacity(), 1);
    expect(find.text('TimeCapsule'), findsOneWidget);
    expect(find.text('Capture today, cherish forever.'), findsOneWidget);

    session.pending.complete(null);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('splash')), findsNothing);
    expect(find.text('Create your account'), findsWidgets); // signed out: Landing, not Log in
    expect(find.text('Welcome back'), findsNothing);
  });
}
