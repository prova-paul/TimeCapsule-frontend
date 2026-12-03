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
  static const divider = Color(0xFFF1DCE4); // plum100: card hairlines, chip and segmented outlines
  static const rose100 = Color(0xFFFADCE6); // chip hover
  static const rose200 = Color(0xFFF6C4D5); // secondary button border
  static const rose300 = Color(0xFFF09AB7); // dashed upload border, avatar gradient start
  static const rose500 = Color(0xFFE0527F); // input focus
  static const plum400 = Color(0xFFB99AAA); // decorative chevrons (not for text)
  static const bannerFade = Color(0xFFFDEBF1); // the Timeline banner's text side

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
  static const paper = Color(0xFFFFFDF9);
  static const paperRule = Color(0xFFF8E6EC); // the letter's ruled lines
  static const blushDisc = Color(0xFFFCE3EB); // soft disc behind auth illustrations
  static const petalSoft = Color(0xFFF7B6C8);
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

  // The demo's cosmos flowers and the Timeline banner's sun-hat scene (art.js "hat").
  static const petalPink = Color(0xFFF7C4D3);
  static const petalRose = Color(0xFFEE9DB8);
  static const petalHot = Color(0xFFE77E9E);
  static const pollenDeep = Color(0xFFE0A24A);
  static const hatSkyTop = Color(0xFFF6C2D2);
  static const hatSkyMid = Color(0xFFFAD7CF);
  static const hatSkyLow = Color(0xFFFCE6DA);
  static const hatSun = Color(0xFFFFF5E3);
  static const hatField = Color(0xFFEBA9BF);
  static const hatDress = Color(0xFFE8A9B8);
  static const hairTop = Color(0xFF4A2C33);
  static const hairLow = Color(0xFF6B3F45);
  static const hatBrim = Color(0xFFC8A07E);
  static const hatCrown = Color(0xFFB88D6C);
  static const hatBand = Color(0xFF8C5A4A);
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

  /// Primary buttons at rest, and selected chips.
  static const button = [BoxShadow(color: Color(0x38CC3A6C), offset: Offset(0, 4), blurRadius: 12)];
  static const chip = [BoxShadow(color: Color(0x40CC3A6C), offset: Offset(0, 4), blurRadius: 10)];

  /// The bottom nav's + and other glowing rose circles.
  static const glow = [BoxShadow(color: Color(0x52CC3A6C), offset: Offset(0, 8), blurRadius: 22)];

  /// The floating bottom nav and editor action bar.
  static const floating = [BoxShadow(color: Color(0x2EA82A5B), offset: Offset(0, 10), blurRadius: 30)];

  /// A status badge sitting on a cover image.
  static const badge = [BoxShadow(color: Color(0x2E25234A), offset: Offset(0, 2), blurRadius: 8)];

  /// The large Profile avatar.
  static const avatar = [BoxShadow(color: Color(0x33A82A5B), offset: Offset(0, 8), blurRadius: 24)];
}

abstract final class AppGradients {
  /// Primary buttons, selected chips, active nav (C-02); white stays ≥ 4.5 : 1 across it.
  static const rose = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AppColors.primary, AppColors.primaryHover]);
  static const blush = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFFFF6F8), Color(0xFFFCE3EB), Color(0xFFF9D5E1)]);
  /// The demo's `.avatar`: rose300 → rose600, behind a decorative initial.
  static const avatar = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AppColors.rose300, Color(0xFFCC3A6C)]);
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
  (name: 'heading on accent (Unlocked badge)', foreground: AppColors.heading, background: AppColors.accent, minRatio: 4.5),
  (name: 'primaryStrong on secondary (Write with AI, upload tile)', foreground: AppColors.primaryStrong, background: AppColors.secondary, minRatio: 4.5),
];

TextStyle _style(String family, double size, double height, FontWeight weight, [Color color = AppColors.text]) =>
    TextStyle(fontFamily: family, fontSize: size, height: height / size, fontWeight: weight, color: color);

/// Script lines: taglines, salutations, quotes (bundled Lora Italic 400, C-05).
final scriptTextStyle = _style(AppFonts.serif, 18, 26, FontWeight.w400).copyWith(fontStyle: FontStyle.italic);

/// The reading style for an Unlocked Message.
final messageTextStyle = _style(AppFonts.serif, 18, 30, FontWeight.w400);

/// A field's label above it (the demo's `.field > label`): 600 13/18 wine.
final fieldLabelStyle = _style(AppFonts.sans, 13, 18, FontWeight.w600, AppColors.heading);

/// Small help text under a field or beside a heading: 400 13/18 plum600.
final helpTextStyle = _style(AppFonts.sans, 13, 18, FontWeight.w400, AppColors.textSecondary);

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

// Clears the primary button's gradient painter so a style's own fill shows (styles merge over the theme).
Widget _plainBackground(BuildContext context, Set<WidgetState> states, Widget? child) => child!;

ButtonStyle _filled(Color fill, Color hover, Color label) => ButtonStyle(
      backgroundBuilder: _plainBackground,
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

/// The demo's `.btn-primary`: rose gradient pill with a soft rose shadow; disabled at half opacity.
final _primary = _filled(AppColors.primary, AppColors.primaryHover, AppColors.onPrimary).copyWith(
  backgroundColor: const WidgetStatePropertyAll(Colors.transparent),
  foregroundColor: const WidgetStatePropertyAll(AppColors.onPrimary),
  backgroundBuilder: (context, states, child) => Opacity(
    opacity: states.contains(WidgetState.disabled) ? .5 : 1,
    child: DecoratedBox(
      decoration: ShapeDecoration(
        shape: _pill,
        gradient: AppGradients.rose,
        shadows: states.contains(WidgetState.hovered) ? AppShadows.glow : AppShadows.button,
      ),
      child: child,
    ),
  ),
);

abstract final class AppButtonStyles {
  /// The demo's `.btn-secondary`: white, rose200 border, rose700 label.
  static final secondary = _filled(AppColors.surface, AppColors.secondary, AppColors.primaryStrong).copyWith(
    side: WidgetStateProperty.resolveWith((s) => BorderSide(
          color: s.contains(WidgetState.focused) ? AppColors.primaryStrong : AppColors.rose200,
          width: s.contains(WidgetState.focused) ? AppSizes.focusRing : 1,
        )),
  );

  /// The demo's `.btn-lg`: 52 px tall, 15 px label.
  static final large = ButtonStyle(
    minimumSize: const WidgetStatePropertyAll(Size(AppSizes.target, 52)),
    padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 28)),
    textStyle: WidgetStatePropertyAll(_textTheme.labelLarge!.copyWith(fontSize: 15)),
  );

  /// The demo's `.btn-sm`: 40 px tall, 13 px label.
  static final small = ButtonStyle(
    minimumSize: const WidgetStatePropertyAll(Size(40, 40)),
    tapTargetSize: MaterialTapTargetSize.shrinkWrap, // 40 px like the demo (above the 24 px WCAG 2.2 minimum)
    padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: AppSpacing.lg)),
    textStyle: WidgetStatePropertyAll(_textTheme.labelLarge!.copyWith(fontSize: 13)),
  );

  /// The demo's `.ai-btn`: rose50 fill, rose700 label.
  static final soft = _filled(AppColors.secondary, AppColors.rose100, AppColors.primaryStrong);

  /// Text button in the error colour (Delete draft).
  static final dangerText = ButtonStyle(foregroundColor: const WidgetStatePropertyAll(AppColors.error));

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
    // Phone sizing at every width (desktop browsers default to compact, which shrinks chips and controls).
    visualDensity: VisualDensity.standard,
    iconTheme: const IconThemeData(color: AppColors.text, size: AppSizes.icon),
    filledButtonTheme: FilledButtonThemeData(style: _primary),
    outlinedButtonTheme: OutlinedButtonThemeData(style: AppButtonStyles.secondary),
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
      hoverColor: Colors.transparent, // the demo's inputs stay white on hover; only the border tints
      constraints: const BoxConstraints(minHeight: 50),
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: 13),
      labelStyle: _textTheme.labelMedium,
      floatingLabelBehavior: FloatingLabelBehavior.never,
      prefixIconColor: AppColors.textSecondary,
      suffixIconColor: AppColors.textSecondary,
      prefixIconConstraints: const BoxConstraints(minWidth: 46, minHeight: 20),
      hintStyle: _style(AppFonts.sans, 15, 22, FontWeight.w400, AppColors.textSecondary),
      errorStyle: _textTheme.labelMedium!.copyWith(color: AppColors.error),
      border: _border(AppColors.borderInput, 1),
      enabledBorder: _border(AppColors.borderInput, 1),
      disabledBorder: _border(AppColors.divider, 1),
      focusedBorder: _border(AppColors.rose500, 2),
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
    // The demo's `.chip`: rose50 pill, 13 px medium plum; selected = Rosewood + white.
    chipTheme: ChipThemeData(
      shape: _pill,
      side: BorderSide.none,
      showCheckmark: false,
      backgroundColor: AppColors.secondary,
      selectedColor: AppColors.primary,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 11), // 38 px like the demo's chip
      labelPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      // A state colour, not a WidgetStateTextStyle: Chip resolves only the colour, so the label would get none.
      labelStyle: _style(AppFonts.sans, 13, 20, FontWeight.w500, WidgetStateColor.resolveWith((s) => s.contains(WidgetState.selected) ? AppColors.surface : AppColors.text)),
      secondaryLabelStyle: _style(AppFonts.sans, 13, 20, FontWeight.w500, AppColors.surface),
      checkmarkColor: AppColors.surface,
      iconTheme: const IconThemeData(size: 16, color: AppColors.text),
    ),
    // The demo's `.seg`: white pill with a plum100 hairline; selected = rose50 + rose700.
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        shape: const WidgetStatePropertyAll(_pill),
        minimumSize: const WidgetStatePropertyAll(Size(0, 44)),
        padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 14)),
        side: const WidgetStatePropertyAll(BorderSide(color: AppColors.divider)),
        textStyle: WidgetStatePropertyAll(_style(AppFonts.sans, 13, 13, FontWeight.w500)),
        backgroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? AppColors.secondary : AppColors.surface),
        foregroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? AppColors.primaryStrong : AppColors.textSecondary),
      ),
    ),
    radioTheme: RadioThemeData(
      fillColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? AppColors.primary : AppColors.borderInput),
    ),
    switchTheme: SwitchThemeData(
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? AppColors.primary : AppColors.divider),
      thumbColor: const WidgetStatePropertyAll(AppColors.surface),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      dragHandleColor: AppColors.divider,
      dragHandleSize: Size(40, 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.dialog))),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.text,
      contentTextStyle: _textTheme.bodyMedium!.copyWith(color: AppColors.surface),
      shape: _pill,
      behavior: SnackBarBehavior.floating,
      // Above the floating bottom nav and the editor's action bar, as the demo's toast (bottom: 104 px).
      insetPadding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, 104),
    ),
  );
}

/// The unlock animation (docs/local-unlock-notifications.md): midnight navy, pastel-pink envelope, warm gold light.
abstract final class AppUnlock {
  static const nightTop = Color(0xFF2C2858);
  static const nightLow = Color(0xFF1A1736);
  static const envLight = Color(0xFFFDEBF0);
  static const env = Color(0xFFF9D6E0);
  static const envMid = Color(0xFFF3C2D0);
  static const envDeep = Color(0xFFE6A2B7);
  static const gold = Color(0xFFFFD08F);
  static const goldDeep = Color(0xFFF0A35C);
  static const ink = Color(0xFFFDEAF0);
  static const inkSoft = Color(0xFFF2C9D6);
  static const glowPink = Color(0xFFF07AA0);
  static const titleGlow = Color(0x99F07AA0);
  static const duskTop = Color(0x003A2F66);
  static const duskViolet = Color(0xCC7A4C8E);
  static const duskRose = Color(0xFFE68E9E);
  static const duskLow = Color(0x00F6B6A8);
  static const hills = Color(0xFF2B2149);
  static const pinkTop = Color(0xFF4A3770);
  static const pinkMid = Color(0xFFE9A9C2);
  static const pinkLow = Color(0xFFF9DDE6);
  static const pocketShade = Color(0x40632345);
  static const pocketShadeClear = Color(0x00632345);
  static const foldShadow = Color(0xFF7A2E4F);
  static const photoShadow = Color(0x40160F2E);
  static const photoPaper = Color(0xFFFFFBF8);
  static const cardShadow = Color(0x66100B28);
  static const cardTop = Color(0xFFFFF6F4);
  static const cardLow = Color(0xFFFBE6EA);
  static const woodLight = Color(0xFF9A6840);
  static const woodDark = Color(0xFF5C3923);
  static const bronzeLight = Color(0xFFC08D5C);
  static const bronzeDark = Color(0xFF6A4128);
  static const bronzeShine = Color(0xFFF3C994);
  static const sandLight = Color(0xFFFFE0A8);
  static const sandStream = Color(0xFFFFE6B8);
  static const glassEdge = Color(0xFFFFE6D2);
  static const glitter = Color(0xFFFFE7B8);
  static const ring = Color(0xFFFFD9B0);
  static const burstGlow = Color(0xFFFFEBC4);
  static const burstCore = Color(0xFFFFF4DE);
  static const burstHeart = Color(0xFFFFF7E8);
  static const sparkle = Color(0xFFFFF1DA);
  static const petalSoft = Color(0xFFF6A9C2);
  static const readyGlow = Color(0x59E0527F); // a Ready to open card
}
