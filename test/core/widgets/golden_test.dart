import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:time_capsule/core/theme/app_theme.dart';
import 'package:time_capsule/core/widgets/capsule_card.dart';
import 'package:time_capsule/core/widgets/countdown.dart';
import 'package:time_capsule/core/widgets/status_badge.dart';

Widget board(List<Widget> children) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Wrap(spacing: AppSpacing.lg, runSpacing: AppSpacing.lg, children: children),
        ),
      ),
    );

Widget states(Widget Function(WidgetStatesController c) build) => Column(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.sm,
      children: [
        for (final s in [<WidgetState>{}, {WidgetState.hovered}, {WidgetState.focused}, {WidgetState.disabled}])
          build(WidgetStatesController(s)),
      ],
    );

void main() {
  setUp(() => FocusManager.instance.highlightStrategy = FocusHighlightStrategy.alwaysTraditional);

  Future<void> shoot(WidgetTester tester, Widget w, String name, {Size size = const Size(800, 600)}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(w);
    await tester.pump();
    await expectLater(find.byType(Scaffold), matchesGoldenFile('goldens/$name.png'));
  }

  testWidgets('StatusBadge', (t) => shoot(t, board([for (final s in BadgeStatus.values) StatusBadge(status: s)]), 'status_badge', size: const Size(600, 120)));

  testWidgets('CapsuleCard', (t) => shoot(
        t,
        board(const [
          SizedBox(width: 320, child: CapsuleCard(title: 'Letter to future me', status: BadgeStatus.draft, category: 'Personal', date: 'No date yet')),
          SizedBox(
            width: 320,
            child: CapsuleCard(
              title: 'For Mum',
              status: BadgeStatus.upcoming,
              category: 'Celebration',
        date: 'Opens 1 Jan 2030',
              countdown: Countdown(remaining: Duration(days: 12, hours: 3)),
            ),
          ),
        ]),
        'capsule_card',
        size: const Size(720, 420),
      ));

  testWidgets('Buttons: default, hover, focus, disabled', (t) => shoot(
        t,
        board([
          states((c) => FilledButton(statesController: c, onPressed: c.value.contains(WidgetState.disabled) ? null : () {}, child: const Text('Primary'))),
          states((c) => FilledButton(style: AppButtonStyles.secondary, statesController: c, onPressed: c.value.contains(WidgetState.disabled) ? null : () {}, child: const Text('Secondary'))),
          states((c) => TextButton(statesController: c, onPressed: c.value.contains(WidgetState.disabled) ? null : () {}, child: const Text('Link'))),
          states((c) => FilledButton(style: AppButtonStyles.destructive, statesController: c, onPressed: c.value.contains(WidgetState.disabled) ? null : () {}, child: const Text('Delete'))),
        ]),
        'buttons',
        size: const Size(640, 320),
      ));

  testWidgets('Inputs: default, focus, error, disabled', (t) => shoot(
        t,
        board(const [
          SizedBox(width: 260, child: TextField(decoration: InputDecoration(labelText: 'Title'))),
          SizedBox(width: 260, child: TextField(autofocus: true, decoration: InputDecoration(labelText: 'Focused'))),
          SizedBox(width: 260, child: TextField(decoration: InputDecoration(labelText: 'Title', errorText: 'Add a title'))),
          SizedBox(width: 260, child: TextField(enabled: false, decoration: InputDecoration(labelText: 'Disabled'))),
        ]),
        'inputs',
        size: const Size(600, 260),
      ));
}
