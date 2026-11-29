import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:time_capsule/core/theme/app_theme.dart';
import 'package:time_capsule/core/theme/breakpoints.dart';

double _luminance(Color c) {
  double ch(double v) => v <= 0.03928 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * ch(c.r) + 0.7152 * ch(c.g) + 0.0722 * ch(c.b);
}

double contrast(Color a, Color b) {
  final (l1, l2) = (_luminance(a), _luminance(b));
  return (max(l1, l2) + 0.05) / (min(l1, l2) + 0.05);
}

void main() {
  test('Contrast test: every pairing in TPRD §14.1–14.2 meets its WCAG ratio', () {
    expect(contrastPairings, isNotEmpty);
    for (final p in contrastPairings) {
      expect(contrast(p.foreground, p.background), greaterThanOrEqualTo(p.minRatio), reason: p.name);
    }
  });

  test('White on Dusty Rose is never a pairing', () {
    expect(contrast(AppColors.surface, AppColors.primary), lessThan(4.5));
    expect(contrastPairings.where((p) => p.foreground == AppColors.surface && p.background == AppColors.primary), isEmpty);
  });

  test('Raw colour: only the theme file contains colour hex literals', () {
    final hex = RegExp(r'0x[0-9A-Fa-f]{8}|#[0-9A-Fa-f]{6}\b');
    final offenders = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart') && !f.path.endsWith('core/theme/app_theme.dart'))
        .where((f) => hex.hasMatch(f.readAsStringSync()))
        .map((f) => f.path);
    expect(offenders, isEmpty);
  });

  test('Theme is Material 3, light, surface tint off, bundled fonts', () {
    final theme = buildAppTheme();
    expect(theme.useMaterial3, isTrue);
    expect(theme.brightness, Brightness.light);
    expect(theme.colorScheme.surfaceTint, Colors.transparent);
    expect(theme.textTheme.headlineMedium!.fontFamily, 'Lora');
    expect(theme.textTheme.bodyLarge!.fontFamily, 'Inter');
  });

  test('One breakpoints file: <600 one column, 600–1023 two, ≥1024 three or four', () {
    expect(columnsFor(360), 1);
    expect(columnsFor(599), 1);
    expect(columnsFor(600), 2);
    expect(columnsFor(1023), 2);
    expect(columnsFor(1024), 3);
    expect(columnsFor(1920), 4);
    expect(screenPaddingFor(360), AppSpacing.lg);
    expect(screenPaddingFor(800), AppSpacing.xl);
    expect(screenPaddingFor(1280), AppSpacing.xxl);
  });
}
