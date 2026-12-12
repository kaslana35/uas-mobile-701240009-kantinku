import 'package:material_ui/material_ui.dart';

/// Palet terracotta–cream sesuai mockup UI KantinKu.
class AppTheme {
  const AppTheme._();

  static const Color terracotta = Color(0xFFB85C38);
  static const Color terracottaDark = Color(0xFF8E4428);
  static const Color cream = Color(0xFFFBF3E7);
  static const Color surfaceCream = Color(0xFFFFFBF4);
  static const Color cocoa = Color(0xFF4A3428);
  static const Color mutedCocoa = Color(0xFF8A7565);
  static const Color onlineGreen = Color(0xFF3F7D58);
  static const Color offlineAmber = Color(0xFFD97706);
  static const Color danger = Color(0xFFC0392B);

  static ThemeData get light {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: terracotta,
      brightness: Brightness.light,
    ).copyWith(
      primary: terracotta,
      onPrimary: Colors.white,
      secondary: terracottaDark,
      onSecondary: Colors.white,
      surface: surfaceCream,
      onSurface: cocoa,
      error: danger,
      onError: Colors.white,
    );

    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide.none,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: cream,
      appBarTheme: AppBarTheme(
        backgroundColor: cream,
        foregroundColor: cocoa,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: const TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: cocoa,
        ),
      ),
      drawerTheme: const DrawerThemeData(backgroundColor: surfaceCream),
      cardTheme: CardThemeData(
        color: surfaceCream,
        elevation: 1,
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: terracotta,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: terracotta,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: border,
        enabledBorder: border,
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: terracotta, width: 1.5),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        hintStyle: const TextStyle(color: mutedCocoa),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: Colors.white,
        selectedColor: terracotta,
        labelStyle: const TextStyle(color: cocoa),
        secondaryLabelStyle: const TextStyle(color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        side: const BorderSide(color: Color(0xFFE6D7C3)),
      ),
      iconTheme: const IconThemeData(color: cocoa),
      dividerTheme: const DividerThemeData(
        color: Color(0xFFE6D7C3),
        space: 16,
        thickness: 1,
      ),
    );
  }
}
