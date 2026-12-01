import 'package:flutter/material.dart';

/// The only place colours, sizes and fonts are defined ("Rose & Midnight", ADR-0014; docs/design/redesign-design-system.md §2–§8).
abstract final class AppColors {
  static const primary = Color(0xFFCC3A6C); // Rosewood
  static const secondary = Color(0xFFFDEEF3); // Rose 50: chips, Draft badge, secondary buttons
  static const background = Color(0xFFFDF1F4); // Blush page
  static const text = Color(0xFF493044); // Plum body text
  static const heading = Color(0xFF4A1F3D); // Wine headings
  static const accent = Color(0xFFF8D9C8); // Peach: Unlocked badge
  static const surface = Color(0xFFFFFFFF);

  static const onPrimary = surface; // C-01: white on Rosewood (4.78 : 1 and up)
  static const primaryHover = Color(0xFFB8325F);
  static const primaryStrong = Color(0xFFC2336A); // links, focus ring, rose text
  static const textSecondary = Color(0xFF7A5F72);
  static const borderInput = Color(0xFF9C7C8B);
  static const divider = Color(0xFFF1DCE4);

  // Midnight sections (C-03): splash, side rail, Locked hero. Not a dark theme.
  static const midnight = Color(0xFF25234A);
  static const midnightRaised = Color(0xFF34305E);
  static const starlight = Color(0xFFB9B4D6);
  static const petal = Color(0xFFF7C9D8); // script lines on Midnight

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

/// Colours for decorative illustrations only (flowers, polaroid scenes); never for text.
abstract final class AppArt {
  /// The unlocked letter's warm paper.
  static const paper = Color(0xFFFFFBF6);
  static const petal = Color(0xFFF3A9C0);
  static const petalLight = Color(0xFFFBD3DF);
  static const petalDeep = Color(0xFFE8749C);
  static const pollen = Color(0xFFF4C66B);
  static const stem = Color(0xFF8BA672);
  static const skyTop = Color(0xFF8A6AA6);
  static const skyMid = Color(0xFFE592AE);
  static const skyLow = Color(0xFFFCDCC4);
  static const sun = Color(0xFFFFF4DC);
  static const hillFar = Color(0xFFC98AA5);
  static const hillNear = Color(0xFF93587A);
  static const ground = Color(0xFF5A3350);
  static const silhouette = Color(0xFF2F1B2E);
  static const sandLight = Color(0xFFFBC7D7);
  static const wood = Color(0xFFD9A58E);
  static const glass = Color(0x33FFFFFF);
  static const glow = Color(0x66F7A8C4);
  static const dawnMid = Color(0xFF6E4A6E);
  static const dawnEnd = Color(0xFFF6C9D6);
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
  static const card = 20.0;
  static const control = 14.0;
  static const dialog = 28.0;
}

/// Pink-tinted, never grey.
abstract final class AppShadows {
  static const card = [
    BoxShadow(color: Color(0x0DA82A5B), offset: Offset(0, 1), blurRadius: 2),
    BoxShadow(color: Color(0x12A82A5B), offset: Offset(0, 8), blurRadius: 24),
  ];
  static const raised = [
    BoxShadow(color: Color(0x14A82A5B), offset: Offset(0, 4), blurRadius: 10),
    BoxShadow(color: Color(0x1FA82A5B), offset: Offset(0, 18), blurRadius: 40),
  ];
}

abstract final class AppGradients {
  /// Primary buttons, selected chips, active nav (C-02); white stays ≥ 4.5 : 1 across it.
  static const rose = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AppColors.primary, AppColors.primaryHover]);
  static const blush = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFFFF6F8), Color(0xFFFCE3EB), Color(0xFFF9D5E1)]);
  static const night = RadialGradient(center: Alignment(0, .24), radius: 1.1, colors: [Color(0xFF4A3A72), Color(0xFF2C2852), Color(0xFF1E1C3E)]);
}

/// One signature curve and three durations (spec §8); every animation also checks reduced motion.
abstract final class AppDurations {
  static const fast = Duration(milliseconds: 160);
  static const base = Duration(milliseconds: 280);
  static const slow = Duration(milliseconds: 480);
}

abstract final class AppCurves {
  static const standard = Cubic(.22, .8, .24, 1);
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
  (name: 'surface on text (snackbar)', foreground: AppColors.surface, background: AppColors.text, minRatio: 4.5),
  (name: 'surface on midnight (Sealed badge, Midnight sections)', foreground: AppColors.surface, background: AppColors.midnight, minRatio: 4.5),
  (name: 'starlight on midnight', foreground: AppColors.starlight, background: AppColors.midnight, minRatio: 4.5),
  (name: 'petal on midnight', foreground: AppColors.petal, background: AppColors.midnight, minRatio: 4.5),
  (name: 'surface on primary (Upcoming badge, selected chip)', foreground: AppColors.surface, background: AppColors.primary, minRatio: 4.5),
  (name: 'text on accent (Unlocked badge)', foreground: AppColors.text, background: AppColors.accent, minRatio: 4.5),
  (name: 'heading on background', foreground: AppColors.heading, background: AppColors.background, minRatio: 4.5),
  (name: 'textSecondary on secondary', foreground: AppColors.textSecondary, background: AppColors.secondary, minRatio: 4.5),
];

TextStyle _style(String family, double size, double height, FontWeight weight, [Color color = AppColors.text]) =>
    TextStyle(fontFamily: family, fontSize: size, height: height / size, fontWeight: weight, color: color);

/// Script lines: taglines, salutations, quotes (bundled Lora Italic 400, C-05).
final scriptTextStyle = _style(AppFonts.serif, 18, 26, FontWeight.w400).copyWith(fontStyle: FontStyle.italic);

/// The reading style for an Unlocked Message.
final messageTextStyle = _style(AppFonts.serif, 18, 30, FontWeight.w400);

final _textTheme = TextTheme(
  displaySmall: _style(AppFonts.serif, 36, 44, FontWeight.w500, AppColors.heading),
  headlineMedium: _style(AppFonts.serif, 28, 36, FontWeight.w500, AppColors.heading),
  titleLarge: _style(AppFonts.serif, 22, 28, FontWeight.w500, AppColors.heading),
  titleMedium: _style(AppFonts.serif, 18, 24, FontWeight.w500, AppColors.heading),
  bodyLarge: _style(AppFonts.sans, 16, 24, FontWeight.w400),
  bodyMedium: _style(AppFonts.sans, 14, 20, FontWeight.w400),
  labelLarge: _style(AppFonts.sans, 14, 20, FontWeight.w600),
  labelMedium: _style(AppFonts.sans, 12, 16, FontWeight.w500, AppColors.textSecondary),
  labelSmall: _style(AppFonts.sans, 12, 16, FontWeight.w500),
);

const _pill = StadiumBorder();
const _minTarget = Size(AppSizes.target, AppSizes.target);

// Keyboard focus ring: 2 px primaryStrong on every button.
final _focusSide = WidgetStateProperty.resolveWith<BorderSide?>(
  (s) => s.contains(WidgetState.focused) ? const BorderSide(color: AppColors.primaryStrong, width: AppSizes.focusRing) : null,
);

ButtonStyle _filled(Color fill, Color hover, Color label) => ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(_minTarget),
      padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: AppSpacing.xl)),
      shape: const WidgetStatePropertyAll(_pill),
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
        shape: const WidgetStatePropertyAll(_pill),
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
    chipTheme: ChipThemeData(
      shape: _pill,
      side: BorderSide.none,
      backgroundColor: AppColors.secondary,
      selectedColor: AppColors.primary,
      labelStyle: _textTheme.labelLarge!.copyWith(color: AppColors.text),
      secondaryLabelStyle: _textTheme.labelLarge!.copyWith(color: AppColors.surface),
      checkmarkColor: AppColors.surface,
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        shape: const WidgetStatePropertyAll(_pill),
        side: const WidgetStatePropertyAll(BorderSide(color: AppColors.divider)),
        backgroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? AppColors.secondary : AppColors.surface),
        foregroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? AppColors.primaryStrong : AppColors.textSecondary),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.text,
      contentTextStyle: _textTheme.bodyMedium!.copyWith(color: AppColors.surface),
      shape: _pill,
      behavior: SnackBarBehavior.floating,
    ),
  );
}
