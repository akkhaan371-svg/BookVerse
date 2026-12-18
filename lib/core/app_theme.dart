import 'package:material_ui/material_ui.dart';

/// BookVerse HCI design system.
///
/// The palette keeps the existing navy, ivory and gold identity while
/// providing reusable semantic colours for accessible feedback and states.
abstract final class BvColors {
  static const navy = Color(0xFF13223F);
  static const navyDark = Color(0xFF0B1528);
  static const forest = Color(0xFF1E4D3B);
  static const ivory = Color(0xFFFBF7EF);
  static const paper = Color(0xFFFFFDF8);
  static const gold = Color(0xFFC9A44C);
  static const goldSoft = Color(0xFFF4E9CB);
  static const ink = Color(0xFF1A2233);
  static const muted = Color(0xFF626B78);
  static const border = Color(0xFFE4DDCF);
  static const success = Color(0xFF246B4A);
  static const danger = Color(0xFFB3261E);
  static const warning = Color(0xFF8A5A00);
  static const info = Color(0xFF245B8F);
  static const focus = Color(0xFF1B66C9);
  static const disabled = Color(0xFF8A8F98);
}

/// Font family for headings (declared in pubspec.yaml).
const String headingFont = 'Playfair';

/// Shared text styles. Body text uses the platform font for legibility,
/// including Urdu fonts supplied by the operating system.
abstract final class BvText {
  static const hero = TextStyle(
    fontFamily: headingFont,
    fontSize: 38,
    height: 1.12,
    fontWeight: FontWeight.w700,
    color: Colors.white,
  );

  static const title = TextStyle(
    fontFamily: headingFont,
    fontSize: 26,
    height: 1.2,
    fontWeight: FontWeight.w700,
    color: BvColors.ink,
  );

  static const section = TextStyle(
    fontFamily: headingFont,
    fontSize: 21,
    height: 1.25,
    fontWeight: FontWeight.w700,
    color: BvColors.ink,
  );

  static const body = TextStyle(fontSize: 15, height: 1.5, color: BvColors.ink);

  static const caption = TextStyle(
    fontSize: 12.5,
    height: 1.4,
    color: BvColors.muted,
  );
}

ThemeData buildBookVerseTheme() {
  const radius = BorderRadius.all(Radius.circular(14));
  const cardRadius = BorderRadius.all(Radius.circular(18));

  final scheme =
      ColorScheme.fromSeed(
        seedColor: BvColors.navy,
        brightness: Brightness.light,
      ).copyWith(
        primary: BvColors.navy,
        onPrimary: Colors.white,
        secondary: BvColors.gold,
        onSecondary: BvColors.navyDark,
        surface: Colors.white,
        onSurface: BvColors.ink,
        error: BvColors.danger,
        onError: Colors.white,
      );

  final baseTextTheme = ThemeData(useMaterial3: true).textTheme;

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: BvColors.ivory,
    visualDensity: VisualDensity.standard,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    splashFactory: InkSparkle.splashFactory,
    textTheme: baseTextTheme
        .apply(bodyColor: BvColors.ink, displayColor: BvColors.ink)
        .copyWith(
          bodyLarge: BvText.body,
          bodyMedium: BvText.body.copyWith(fontSize: 14),
          bodySmall: BvText.caption,
          labelLarge: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),

    // App bars remain calm and visually consistent across every screen.
    appBarTheme: const AppBarTheme(
      backgroundColor: BvColors.ivory,
      foregroundColor: BvColors.ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: headingFont,
        fontSize: 22,
        fontWeight: FontWeight.w700,
        color: BvColors.ink,
      ),
      iconTheme: IconThemeData(color: BvColors.navy),
    ),

    // Clear form boundaries, strong focus feedback and readable errors.
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      hintStyle: const TextStyle(color: BvColors.muted, fontSize: 14),
      labelStyle: const TextStyle(color: BvColors.ink),
      helperStyle: const TextStyle(color: BvColors.muted, fontSize: 12),
      errorStyle: const TextStyle(
        color: BvColors.danger,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: const OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: BvColors.border),
      ),
      enabledBorder: const OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: BvColors.border),
      ),
      focusedBorder: const OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: BvColors.focus, width: 2),
      ),
      errorBorder: const OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: BvColors.danger, width: 1.2),
      ),
      focusedErrorBorder: const OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: BvColors.danger, width: 2),
      ),
    ),

    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        borderRadius: cardRadius,
        side: BorderSide(color: BvColors.border),
      ),
    ),

    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: BvColors.navy,
        foregroundColor: Colors.white,
        disabledBackgroundColor: const Color(0xFFE3E5E8),
        disabledForegroundColor: BvColors.disabled,
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        shape: const RoundedRectangleBorder(borderRadius: radius),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
      ),
    ),

    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: BvColors.navy,
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        side: const BorderSide(color: BvColors.border, width: 1.3),
        shape: const RoundedRectangleBorder(borderRadius: radius),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),

    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: BvColors.navy,
        minimumSize: const Size(44, 44),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),

    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: BvColors.navy,
        minimumSize: const Size(44, 44),
        tapTargetSize: MaterialTapTargetSize.padded,
      ),
    ),

    chipTheme: ChipThemeData(
      backgroundColor: Colors.white,
      selectedColor: BvColors.goldSoft,
      checkmarkColor: BvColors.navy,
      side: const BorderSide(color: BvColors.border),
      shape: const StadiumBorder(),
      labelStyle: const TextStyle(
        color: BvColors.ink,
        fontWeight: FontWeight.w600,
      ),
      secondaryLabelStyle: const TextStyle(
        color: BvColors.navy,
        fontWeight: FontWeight.w700,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
    ),

    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: BvColors.navyDark,
      contentTextStyle: const TextStyle(color: Colors.white, fontSize: 14),
      shape: const RoundedRectangleBorder(borderRadius: radius),
      insetPadding: const EdgeInsets.all(16),
    ),

    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: BvColors.goldSoft,
      surfaceTintColor: Colors.transparent,
      height: 68,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
    ),

    navigationRailTheme: const NavigationRailThemeData(
      backgroundColor: BvColors.navy,
      indicatorColor: BvColors.gold,
      selectedIconTheme: IconThemeData(color: BvColors.navy),
      unselectedIconTheme: IconThemeData(color: Colors.white70),
      selectedLabelTextStyle: TextStyle(
        color: BvColors.gold,
        fontWeight: FontWeight.w700,
      ),
      unselectedLabelTextStyle: TextStyle(color: Colors.white70),
    ),

    listTileTheme: const ListTileThemeData(
      iconColor: BvColors.navy,
      textColor: BvColors.ink,
      minVerticalPadding: 8,
      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    ),

    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: BvColors.navyDark,
        borderRadius: BorderRadius.circular(8),
      ),
      textStyle: const TextStyle(color: Colors.white, fontSize: 12),
      waitDuration: const Duration(milliseconds: 500),
    ),

    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: BvColors.forest,
      linearTrackColor: BvColors.goldSoft,
      circularTrackColor: BvColors.goldSoft,
      linearMinHeight: 6,
    ),

    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
    ),

    dividerTheme: const DividerThemeData(
      color: BvColors.border,
      space: 1,
      thickness: 1,
    ),

    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(22)),
      ),
      titleTextStyle: BvText.section,
    ),

    // A clear, high-contrast focus outline helps keyboard and switch users.
    focusColor: BvColors.focus.withValues(alpha: 0.12),
    hoverColor: BvColors.goldSoft.withValues(alpha: 0.45),
  );
}
