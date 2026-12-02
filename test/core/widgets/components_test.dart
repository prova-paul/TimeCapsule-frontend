import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:time_capsule/core/theme/app_theme.dart';
import 'package:time_capsule/core/widgets/app_icon.dart';
import 'package:time_capsule/core/widgets/capsule_card.dart';
import 'package:time_capsule/core/widgets/character_counter.dart';
import 'package:time_capsule/core/widgets/confirm_dialog.dart';
import 'package:time_capsule/core/widgets/countdown.dart';
import 'package:time_capsule/core/widgets/reveal.dart';
import 'package:time_capsule/core/widgets/status_badge.dart';

Widget host(Widget child, {double textScale = 1}) => MaterialApp(
      theme: buildAppTheme(),
      home: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(textScale), size: const Size(360, 800)),
        child: Scaffold(body: SingleChildScrollView(child: Center(child: child))),
      ),
    );

void main() {
  testWidgets('Badge semantics: a screen reader reads the status text, icon hidden', (tester) async {
    final semantics = tester.ensureSemantics();
    for (final s in BadgeStatus.values) {
      await tester.pumpWidget(host(StatusBadge(status: s)));
      expect(find.bySemanticsLabel(s.label), findsOneWidget);
      expect(find.byWidgetPredicate((w) => w is AppIcon && w.icon == s.icon), findsOneWidget);
    }
    semantics.dispose();
  });

  testWidgets('HTML in a title is shown literally', (tester) async {
    await tester.pumpWidget(host(const CapsuleCard(title: '<b>hi</b>', status: BadgeStatus.draft, category: 'Personal', date: 'No date yet')));
    expect(find.text('<b>hi</b>'), findsOneWidget);
  });

  testWidgets('200% text: card, badge and countdown do not overflow at 360 px', (tester) async {
    await tester.pumpWidget(host(
      const CapsuleCard(
        title: 'A long capsule title that wraps across lines',
        status: BadgeStatus.upcoming,
        category: 'Celebration',
        date: 'Opens 1 Jan 2030',
        countdown: Countdown(remaining: Duration(days: 12, hours: 3, minutes: 4)),
      ),
      textScale: 2,
    ));
    expect(tester.takeException(), isNull);
  });

  test('Countdown text', () {
    expect(countdownText(const Duration(days: 2, hours: 3, minutes: 4, seconds: 5)), '2d 3h 4m');
    expect(countdownText(const Duration(hours: 1, minutes: 2, seconds: 3)), '1h 2m 3s');
    expect(countdownText(Duration.zero), '0s');
  });

  testWidgets('CharacterCounter shows from 80 % and turns error colour at the limit', (tester) async {
    await tester.pumpWidget(host(const CharacterCounter(length: 79, max: 100)));
    expect(find.byType(Text), findsNothing);
    await tester.pumpWidget(host(const CharacterCounter(length: 80, max: 100)));
    expect(find.text('80 / 100'), findsOneWidget);
    await tester.pumpWidget(host(const CharacterCounter(length: 100, max: 100)));
    expect(tester.widget<Text>(find.text('100 / 100')).style!.color, AppColors.error);
  });

  testWidgets('ConfirmDialog returns true only on confirm', (tester) async {
    bool? result;
    await tester.pumpWidget(host(Builder(
      builder: (context) => TextButton(
        onPressed: () async => result = await showConfirmDialog(context, title: 'Delete?', message: 'Gone for good.', confirmLabel: 'Delete', destructive: true),
        child: const Text('open'),
      ),
    )));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(result, isFalse);
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(result, isTrue);
  });

  testWidgets('Buttons have 48 px targets', (tester) async {
    await tester.pumpWidget(host(FilledButton(onPressed: () {}, child: const Text('Go'))));
    expect(tester.getSize(find.byType(FilledButton)).height, greaterThanOrEqualTo(48));
  });

  group('Entrance motion (#37)', () {
    Widget app({required bool reduce}) => MaterialApp(
          home: MediaQuery(data: MediaQueryData(disableAnimations: reduce), child: const Reveal(child: Text('Hello'))),
        );

    testWidgets('Content rises in once when motion is allowed', (tester) async {
      await tester.pumpWidget(app(reduce: false));
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pumpAndSettle();
      expect(tester.hasRunningAnimations, isFalse);
      expect(find.text('Hello'), findsOneWidget);
    });

    testWidgets('With reduced motion the entrance animation does not run', (tester) async {
      await tester.pumpWidget(app(reduce: true));
      expect(tester.hasRunningAnimations, isFalse);
      expect(tester.widget<Opacity>(find.ancestor(of: find.text('Hello'), matching: find.byType(Opacity)).first).opacity, 1);
    });
  });
}
