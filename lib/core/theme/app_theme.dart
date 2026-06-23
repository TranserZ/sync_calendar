import 'package:flutter/material.dart';

class AppTheme {
  // Brand palette
  static const Color chocolateDark  = Color(0xFF3A2014);
  static const Color chocolateLight = Color(0xFF6E4938);
  static const Color cream          = Color(0xFFFBF5EC);
  static const Color blush          = Color(0xFFFAECF2);
  static const Color dustyPink      = Color(0xFFBD7D9E);
  static const Color dustyPinkDark  = Color(0xFF9C4F76);
  static const Color plumAccent     = Color(0xFFA98BBF);
  static const Color tanAccent      = Color(0xFFC79A5E);

  // Semantic aliases (backward-compatible)
  static const Color primary    = chocolateDark;
  static const Color secondary  = dustyPinkDark;
  static const Color background = cream;
  static const Color surface    = Color(0xFFFFFFFF);
  static const Color error      = Color(0xFFE74C3C);

  static ThemeData get light => ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: chocolateDark,
      brightness: Brightness.light,
    ).copyWith(
      primary: chocolateDark,
      onPrimary: Colors.white,
      primaryContainer: chocolateLight,
      onPrimaryContainer: Colors.white,
      secondary: dustyPinkDark,
      onSecondary: Colors.white,
      secondaryContainer: blush,
      onSecondaryContainer: chocolateDark,
      tertiary: plumAccent,
      onTertiary: Colors.white,
      tertiaryContainer: const Color(0xFFF0EBF8),
      onTertiaryContainer: chocolateDark,
      surface: Colors.white,
      onSurface: chocolateDark,
      error: error,
      onError: Colors.white,
    ),
    scaffoldBackgroundColor: cream,
    appBarTheme: const AppBarTheme(
      backgroundColor: cream,
      foregroundColor: chocolateDark,
      elevation: 0,
      centerTitle: false,
      surfaceTintColor: Colors.transparent,
      iconTheme: IconThemeData(color: chocolateDark),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      shadowColor: Color(0x1A3A2014),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: chocolateDark, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      hintStyle: TextStyle(color: chocolateLight.withValues(alpha: 0.6)),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: chocolateDark,
        foregroundColor: Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: chocolateDark),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: chocolateDark,
        side: const BorderSide(color: chocolateDark),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      ),
    ),
    dividerTheme: const DividerThemeData(color: Color(0xFFEDD9D0)),
    chipTheme: const ChipThemeData(
      backgroundColor: cream,
      selectedColor: chocolateDark,
      labelStyle: TextStyle(color: chocolateDark),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: chocolateDark,
      foregroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(18)),
      ),
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: Colors.white,
      selectedItemColor: chocolateDark,
      unselectedItemColor: Color(0xFFBBA99F),
      elevation: 0,
      type: BottomNavigationBarType.fixed,
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: chocolateDark,
      contentTextStyle: TextStyle(color: Colors.white),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(10)),
      ),
      behavior: SnackBarBehavior.floating,
    ),
  );

  static ThemeData get dark => ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: chocolateDark,
      brightness: Brightness.dark,
    ),
    scaffoldBackgroundColor: const Color(0xFF1A0F0A),
  );

  // Category color palette (updated to match new brand)
  static const List<Color> categoryColors = [
    Color(0xFF9C4F76), // Dusty Pink Dark
    Color(0xFFA98BBF), // Plum
    Color(0xFFC79A5E), // Tan
    Color(0xFF6E4938), // Chocolate Light
    Color(0xFF5F9EA0), // Cadet Blue
    Color(0xFF8E7BB5), // Medium Purple
    Color(0xFFD4847A), // Rose
    Color(0xFF7B9E87), // Sage Green
  ];

  // Heatmap colors: cream → blush → dustyPink → chocolateDark
  static const List<Color> heatmapGradient = [
    Color(0xFFF5EDE3), // lightest (0 members)
    Color(0xFFF0D6E4), // blush
    Color(0xFFD4A0BE), // mid pink
    Color(0xFFBD7D9E), // dusty pink
    Color(0xFF3A2014), // chocolate (all members)
  ];
}
