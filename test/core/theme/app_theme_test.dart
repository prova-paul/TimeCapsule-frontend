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
  test('Contrast test: every pairing in the theme meets its WCAG ratio', () {
    expect(contrastPairings, isNotEmpty);
    for (final p in contrastPairings) {
      expect(contrast(p.foreground, p.background), greaterThanOrEqualTo(p.minRatio), reason: p.name);
    }
  });

  test('White on Rosewood: the primary button label passes 4.5 : 1 across the whole gradient (C-01, ADR-0014)', () {
    expect(AppColors.onPrimary, AppColors.surface);
    for (final c in AppGradients.rose.colors) {
      expect(contrast(AppColors.onPrimary, c), greaterThanOrEqualTo(4.5));
    }
  });

  test('Rose & Midnight tokens: blush page, wine headings, Midnight sections (ADR-0014)', () {
    final theme = buildAppTheme();
    expect(theme.scaffoldBackgroundColor, AppColors.background);
    expect(AppColors.background, const Color(0xFFFDF1F4));
    expect(AppColors.primary, const Color(0xFFCC3A6C));
    expect(theme.textTheme.headlineMedium!.color, AppColors.heading);
    expect(contrast(AppColors.heading, AppColors.background), greaterThanOrEqualTo(4.5));
    expect(contrast(AppColors.surface, AppColors.midnight), greaterThanOrEqualTo(4.5));
    expect(contrast(AppColors.starlight, AppColors.midnight), greaterThanOrEqualTo(4.5));
  });

  test('Lora Italic 400 is bundled and registered; nothing is fetched at runtime (C-05)', () {
    expect(File('assets/fonts/Lora-Italic.ttf').existsSync(), isTrue);
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('assets/fonts/Lora-Italic.ttf'));
    expect(RegExp(r'Lora-Italic\.ttf\s*\n\s*style: italic').hasMatch(pubspec), isTrue);
    expect(scriptTextStyle.fontFamily, 'Lora');
    expect(scriptTextStyle.fontStyle, FontStyle.italic);
  });

  test('Pill buttons and chips', () {
    final shape = buildAppTheme().filledButtonTheme.style!.shape!.resolve({});
    expect(shape, isA<StadiumBorder>());
  });

  test('Motion tokens: one curve, three durations (spec §8)', () {
    expect(AppDurations.fast, const Duration(milliseconds: 160));
    expect(AppDurations.base, const Duration(milliseconds: 280));
    expect(AppDurations.slow, const Duration(milliseconds: 480));
    expect(AppCurves.standard, const Cubic(.22, .8, .24, 1));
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
