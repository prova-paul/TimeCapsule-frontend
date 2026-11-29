import 'package:flutter/material.dart';

/// The only place colours, sizes and fonts are defined (TPRD §14, "Soft Rose & Ivory").
abstract final class AppColors {
  static const primary = Color(0xFFD98FA5); // Dusty Rose
  static const secondary = Color(0xFFF8E9ED); // Blush Pink
  static const background = Color(0xFFFFF9F6); // Warm Ivory
  static const text = Color(0xFF493044); // Deep Plum
  static const accent = Color(0xFFE8C7B9); // Muted Peach
  static const surface = Color(0xFFFFFFFF);

  static const onPrimary = text; // D-24: never white on Dusty Rose
  static const primaryHover = Color(0xFFDC98AC);
  static const primaryStrong = Color(0xFF9A4A63);
  static const textSecondary = Color(0xFF7A5F72);
  static const borderInput = Color(0xFF9C7C8B);
  static const divider = Color(0xFFE7D3DA);

  static const error = Color(0xFFB3261E);
  static const onErrorContainer = Color(0xFF8C1D18);
  static const errorContainer = Color(0xFFFBE4E2);
  static const success = Color(0xFF2E7D5B);
  static const onSuccessContainer = Color(0xFF1E5E43);
  static const successContainer = Color(0xFFE1F1E8);
  static const warning = Color(0xFF8A5A00);
  static const onWarningContainer = Color(0xFF6B4500);
  static const warningContainer = Color(0xFFFBEBD0);

  static final disabled = text.withValues(alpha: 0.38);
  static final scrim = text.withValues(alpha: 0.40);
}

abstract final class AppSpacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;
  static const xxxl = 48.0;
  static const xxxxl = 64.0;
}

abstract final class AppSizes {
  static const target = 48.0;
  static const icon = 24.0;
  static const iconDense = 20.0;
  static const focusRing = 2.0;
  static const maxContentWidth = 1280.0;
  static const readingWidth = 680.0;
  static const coverAspect = 16 / 9;
}

abstract final class AppRadius {
  static const card = 16.0;
  static const control = 12.0;
  static const dialog = 24.0;
}

abstract final class AppShadows {
  static const card = [
    BoxShadow(color: Color(0x0F493044), offset: Offset(0, 1), blurRadius: 2),
    BoxShadow(color: Color(0x0F493044), offset: Offset(0, 4), blurRadius: 12),
  ];
  static const raised = [
    BoxShadow(color: Color(0x14493044), offset: Offset(0, 2), blurRadius: 4),
    BoxShadow(color: Color(0x1A493044), offset: Offset(0, 12), blurRadius: 32),
  ];
}

abstract final class AppDurations {
  static const small = Duration(milliseconds: 150);
  static const screen = Duration(milliseconds: 250);
}

abstract final class AppFonts {
  static const serif = 'Lora';
  static const sans = 'Inter';
}

/// Every text, icon and border pairing the theme uses (TPRD §14.1–14.2); the contrast test checks each.
typedef ContrastPairing = ({String name, Color foreground, Color background, double minRatio});

const List<ContrastPairing> contrastPairings = [
  (name: 'text on background', foreground: AppColors.text, background: AppColors.background, minRatio: 4.5),
  (name: 'text on surface', foreground: AppColors.text, background: AppColors.surface, minRatio: 4.5),
  (name: 'onPrimary on primary', foreground: AppColors.onPrimary, background: AppColors.primary, minRatio: 4.5),
  (name: 'onPrimary on primaryHover', foreground: AppColors.onPrimary, background: AppColors.primaryHover, minRatio: 4.5),
  (name: 'primaryStrong on background', foreground: AppColors.primaryStrong, background: AppColors.background, minRatio: 4.5),
  (name: 'primaryStrong on surface', foreground: AppColors.primaryStrong, background: AppColors.surface, minRatio: 4.5),
  (name: 'textSecondary on background', foreground: AppColors.textSecondary, background: AppColors.background, minRatio: 4.5),
  (name: 'textSecondary on surface', foreground: AppColors.textSecondary, background: AppColors.surface, minRatio: 4.5),
  (name: 'borderInput on background', foreground: AppColors.borderInput, background: AppColors.background, minRatio: 3),
  (name: 'borderInput on surface', foreground: AppColors.borderInput, background: AppColors.surface, minRatio: 3),
  (name: 'error on surface', foreground: AppColors.error, background: AppColors.surface, minRatio: 4.5),
  (name: 'surface on error (destructive)', foreground: AppColors.surface, background: AppColors.error, minRatio: 4.5),
  (name: 'onErrorContainer on errorContainer', foreground: AppColors.onErrorContainer, background: AppColors.errorContainer, minRatio: 4.5),
  (name: 'success on surface', foreground: AppColors.success, background: AppColors.surface, minRatio: 4.5),
  (name: 'onSuccessContainer on successContainer', foreground: AppColors.onSuccessContainer, background: AppColors.successContainer, minRatio: 4.5),
  (name: 'warning on surface', foreground: AppColors.warning, background: AppColors.surface, minRatio: 4.5),
  (name: 'onWarningContainer on warningContainer', foreground: AppColors.onWarningContainer, background: AppColors.warningContainer, minRatio: 4.5),
  (name: 'text on divider (secondary button hover)', foreground: AppColors.text, background: AppColors.divider, minRatio: 4.5),
  (name: 'text on secondary (Draft badge)', foreground: AppColors.text, background: AppColors.secondary, minRatio: 4.5),
  (name: 'surface on text (Sealed badge, snackbar)', foreground: AppColors.surface, background: AppColors.text, minRatio: 4.5),
  (name: 'text on accent (Upcoming badge)', foreground: AppColors.text, background: AppColors.accent, minRatio: 4.5),
  (name: 'text on primary (Unlocked badge)', foreground: AppColors.text, background: AppColors.primary, minRatio: 4.5),
];

TextStyle _style(String family, double size, double height, FontWeight weight, [Color color = AppColors.text]) =>
    TextStyle(fontFamily: family, fontSize: size, height: height / size, fontWeight: weight, color: color);

/// The reading style for an Unlocked Message.
final messageTextStyle = _style(AppFonts.serif, 18, 30, FontWeight.w400);

final _textTheme = TextTheme(
  displaySmall: _style(AppFonts.serif, 36, 44, FontWeight.w500),
  headlineMedium: _style(AppFonts.serif, 28, 36, FontWeight.w500),
  titleLarge: _style(AppFonts.serif, 22, 28, FontWeight.w500),
  titleMedium: _style(AppFonts.serif, 18, 24, FontWeight.w500),
  bodyLarge: _style(AppFonts.sans, 16, 24, FontWeight.w400),
  bodyMedium: _style(AppFonts.sans, 14, 20, FontWeight.w400),
  labelLarge: _style(AppFonts.sans, 14, 20, FontWeight.w600),
  labelMedium: _style(AppFonts.sans, 12, 16, FontWeight.w500, AppColors.textSecondary),
  labelSmall: _style(AppFonts.sans, 12, 16, FontWeight.w500),
);

const _controlShape = RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(AppRadius.control)));
const _minTarget = Size(AppSizes.target, AppSizes.target);

// Keyboard focus ring: 2 px primaryStrong on every button.
final _focusSide = WidgetStateProperty.resolveWith<BorderSide?>(
  (s) => s.contains(WidgetState.focused) ? const BorderSide(color: AppColors.primaryStrong, width: AppSizes.focusRing) : null,
);

ButtonStyle _filled(Color fill, Color hover, Color label) => ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(_minTarget),
      padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: AppSpacing.xl)),
      shape: const WidgetStatePropertyAll(_controlShape),
      textStyle: WidgetStatePropertyAll(_textTheme.labelLarge),
      elevation: const WidgetStatePropertyAll(0),
      side: _focusSide,
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      backgroundColor: WidgetStateProperty.resolveWith((s) {
        if (s.contains(WidgetState.disabled)) return AppColors.secondary;
        if (s.contains(WidgetState.hovered) || s.contains(WidgetState.pressed)) return hover;
        return fill;
      }),
      foregroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.disabled) ? AppColors.disabled : label),
    );

abstract final class AppButtonStyles {
  static final secondary = _filled(AppColors.secondary, AppColors.divider, AppColors.text);

  /// Used only in delete confirmations.
  static final destructive = _filled(AppColors.error, AppColors.onErrorContainer, AppColors.surface);
}

OutlineInputBorder _border(Color color, double width) => OutlineInputBorder(
      borderRadius: const BorderRadius.all(Radius.circular(AppRadius.control)),
      borderSide: BorderSide(color: color, width: width),
    );

ThemeData buildAppTheme() {
  const scheme = ColorScheme.light(
    primary: AppColors.primary,
    onPrimary: AppColors.onPrimary,
    secondary: AppColors.primaryStrong,
    onSecondary: AppColors.surface,
    secondaryContainer: AppColors.secondary,
    onSecondaryContainer: AppColors.text,
    tertiary: AppColors.accent,
    onTertiary: AppColors.text,
    surface: AppColors.surface,
    onSurface: AppColors.text,
    onSurfaceVariant: AppColors.textSecondary,
    outline: AppColors.borderInput,
    outlineVariant: AppColors.divider,
    error: AppColors.error,
    onError: AppColors.surface,
    errorContainer: AppColors.errorContainer,
    onErrorContainer: AppColors.onErrorContainer,
    surfaceTint: Colors.transparent,
    shadow: AppColors.text,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.background,
    fontFamily: AppFonts.sans,
    textTheme: _textTheme,
    focusColor: AppColors.primaryStrong,
    dividerColor: AppColors.divider,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    iconTheme: const IconThemeData(color: AppColors.text, size: AppSizes.icon),
    filledButtonTheme: FilledButtonThemeData(style: _filled(AppColors.primary, AppColors.primaryHover, AppColors.onPrimary)),
    textButtonTheme: TextButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(_minTarget),
        shape: const WidgetStatePropertyAll(_controlShape),
        side: _focusSide,
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
        foregroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.disabled) ? AppColors.disabled : AppColors.primaryStrong),
        textStyle: WidgetStateProperty.resolveWith((s) {
          final underline = s.contains(WidgetState.hovered) || s.contains(WidgetState.focused);
          return _textTheme.labelLarge!.copyWith(decoration: underline ? TextDecoration.underline : TextDecoration.none);
        }),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      constraints: const BoxConstraints(minHeight: AppSizes.target),
      labelStyle: _textTheme.labelMedium,
      hintStyle: _textTheme.bodyLarge!.copyWith(color: AppColors.textSecondary),
      errorStyle: _textTheme.labelMedium!.copyWith(color: AppColors.error),
      border: _border(AppColors.borderInput, 1),
      enabledBorder: _border(AppColors.borderInput, 1),
      disabledBorder: _border(AppColors.divider, 1),
      focusedBorder: _border(AppColors.primaryStrong, 2),
      errorBorder: _border(AppColors.error, 2),
      focusedErrorBorder: _border(AppColors.error, 2),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(AppRadius.dialog))),
      titleTextStyle: _textTheme.titleLarge,
      contentTextStyle: _textTheme.bodyLarge,
      barrierColor: AppColors.scrim,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.text,
      contentTextStyle: _textTheme.bodyMedium!.copyWith(color: AppColors.surface),
      shape: _controlShape,
      behavior: SnackBarBehavior.floating,
    ),
  );
}
