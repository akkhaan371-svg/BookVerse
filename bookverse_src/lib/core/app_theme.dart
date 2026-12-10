import 'package:material_ui/material_ui.dart';

/// BookVerse colour palette: deep navy and forest green, warm ivory paper and
/// subtle gold accents. Use these constants instead of typing hex codes in
/// every screen (same idea as OwlColors in the teacher project).
abstract final class BvColors {
  static const navy = Color(0xFF13223F);
  static const navyDark = Color(0xFF0B1528);
  static const forest = Color(0xFF1E4D3B);
  static const ivory = Color(0xFFFBF7EF);
  static const paper = Color(0xFFFFFDF8);
  static const gold = Color(0xFFC9A44C);
  static const goldSoft = Color(0xFFF4E9CB);
  static const ink = Color(0xFF1A2233);
  static const muted = Color(0xFF6B7280);
  static const border = Color(0xFFE9E1D0);
  static const success = Color(0xFF2E7D5B);
  static const danger = Color(0xFFB83A2E);
}

/// Font family for headings (declared in pubspec.yaml).
const String headingFont = 'Playfair';

/// Reusable text styles for headings.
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
    fontWeight: FontWeight.w700,
    color: BvColors.ink,
  );
}

ThemeData buildBookVerseTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: BvColors.navy,
    primary: BvColors.navy,
    secondary: BvColors.gold,
    surface: Colors.white,
  );
  final radius = BorderRadius.circular(14);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: BvColors.ivory,
    textTheme: ThemeData(
      useMaterial3: true,
    ).textTheme.apply(bodyColor: BvColors.ink, displayColor: BvColors.ink),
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
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      hintStyle: const TextStyle(color: BvColors.muted),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      border: OutlineInputBorder(
        borderRadius: radius,
        borderSide: const BorderSide(color: BvColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: const BorderSide(color: BvColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: const BorderSide(color: BvColors.gold, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: const BorderSide(color: BvColors.danger),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: const BorderSide(color: BvColors.danger, width: 1.6),
      ),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: BvColors.border),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: BvColors.navy,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        shape: RoundedRectangleBorder(borderRadius: radius),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: BvColors.navy,
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        side: const BorderSide(color: BvColors.border, width: 1.4),
        shape: RoundedRectangleBorder(borderRadius: radius),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: BvColors.navy,
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: Colors.white,
      // A light gold "selected" colour keeps the dark label readable.
      selectedColor: BvColors.goldSoft,
      checkmarkColor: BvColors.navy,
      side: const BorderSide(color: BvColors.border),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
      labelStyle: const TextStyle(
        color: BvColors.ink,
        fontWeight: FontWeight.w600,
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: BvColors.navyDark,
      contentTextStyle: const TextStyle(color: Colors.white, fontSize: 14),
      shape: RoundedRectangleBorder(borderRadius: radius),
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: BvColors.goldSoft,
      surfaceTintColor: Colors.transparent,
      height: 68,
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
    dividerTheme: const DividerThemeData(color: BvColors.border, space: 1),
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      titleTextStyle: BvText.section,
    ),
  );
}
