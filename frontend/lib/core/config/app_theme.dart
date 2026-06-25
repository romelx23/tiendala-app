import 'package:flutter/material.dart';

class AppTheme {
  // ============ PRIMARY COLORS ============
  // static const _seedColor = Color(0xFF1565C0); // Reserved for future use
  static const _primaryLight = Color(0xFF1557D6);
  static const _primaryDark = Color(0xFF5B9EFF);
  static const _secondaryLight = Color(0xFF15A86B);
  static const _secondaryDark = Color(0xFF5ECFA8);
  static const _tertiaryLight = Color(0xFFFF6B35);
  static const _tertiaryDark = Color(0xFFFFB366);

  // ============ SURFACE COLORS ============
  // Light theme surfaces
  static const _lightBg = Color(0xFFFAFBFC);
  static const _lightSurface = Color(0xFFFFFFFF);
  static const _lightSurfaceVariant = Color(0xFFF4F6FA);
  static const _lightOutline = Color(0xFFD0D8E8);
  static const _lightOutlineVariant = Color(0xFFE0E4F0);

  // Dark theme surfaces
  static const _darkBg = Color(0xFF0F0F0F);
  static const _darkSurface = Color(0xFF1A1A1A);
  static const _darkSurfaceVariant = Color(0xFF242424);
  static const _darkOutline = Color(0xFF505050);
  static const _darkOutlineVariant = Color(0xFF3C3C3C);

  // ============ SEMANTIC COLORS ============
  // static const _successLight = Color(0xFF0B7E4B); // Reserved for future use
  // static const _successDark = Color(0xFF5ECFA8); // Reserved for future use
  static const _errorLight = Color(0xFFB3261E);
  // static const _errorDark = Color(0xFFF9DEDC); // Reserved for future use
  // static const _warningLight = Color(0xFFE65100); // Reserved for future use
  // static const _warningDark = Color(0xFFFFE0B2); // Reserved for future use
  // static const _infoLight = Color(0xFF0B6FA8); // Reserved for future use
  // static const _infoDark = Color(0xFF80D9FF); // Reserved for future use

  // ============ TEXT COLORS ============
  static const _lightTextPrimary = Color(0xFF0B1633);
  static const _lightTextSecondary = Color(0xFF5D6785);
  static const _lightTextTertiary = Color(0xFF8A92A8);

  static const _darkTextPrimary = Color(0xFFFAFBFC);
  static const _darkTextSecondary = Color(0xFFC5CAD4);
  static const _darkTextTertiary = Color(0xFF9EA2AC);

  // ============ LIGHT THEME ============
  static ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: const ColorScheme(
      brightness: Brightness.light,
      primary: _primaryLight,
      onPrimary: Colors.white,
      primaryContainer: Color(0xFFE9F0FF),
      onPrimaryContainer: _primaryLight,
      secondary: _secondaryLight,
      onSecondary: Colors.white,
      secondaryContainer: Color(0xFFE8F5EE),
      onSecondaryContainer: _secondaryLight,
      tertiary: _tertiaryLight,
      onTertiary: Colors.white,
      tertiaryContainer: Color(0xFFFFE8D8),
      onTertiaryContainer: _tertiaryLight,
      error: _errorLight,
      onError: Colors.white,
      errorContainer: Color(0xFFF9DEDC),
      onErrorContainer: _errorLight,
      outline: _lightOutline,
      outlineVariant: _lightOutlineVariant,
      background: _lightBg,
      onBackground: _lightTextPrimary,
      surface: _lightSurface,
      onSurface: _lightTextPrimary,
      surfaceVariant: _lightSurfaceVariant,
      onSurfaceVariant: _lightTextSecondary,
      scrim: Colors.black,
      inverseSurface: Color(0xFF1A1A1A),
      onInverseSurface: Color(0xFFFAFBFC),
      inversePrimary: _primaryDark,
      shadow: Color(0x0D000000),
    ),
    scaffoldBackgroundColor: _lightBg,
    canvasColor: _lightSurface,
    
    // Card Theme
    cardTheme: CardThemeData(
      color: _lightSurface,
      shadowColor: const Color(0x0D000000),
      elevation: 3,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: _lightOutlineVariant),
      ),
    ),

    // AppBar Theme
    appBarTheme: AppBarTheme(
      backgroundColor: _lightSurface,
      foregroundColor: _lightTextPrimary,
      elevation: 1,
      surfaceTintColor: Colors.transparent,
      shadowColor: const Color(0x1A000000),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(20)),
      ),
      centerTitle: false,
      titleTextStyle: const TextStyle(
        color: _lightTextPrimary,
        fontSize: 20,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.15,
      ),
    ),

    // Text Theme
    textTheme: const TextTheme(
      displayLarge: TextStyle(
        fontSize: 57,
        fontWeight: FontWeight.w400,
        color: _lightTextPrimary,
        letterSpacing: -0.25,
      ),
      displayMedium: TextStyle(
        fontSize: 45,
        fontWeight: FontWeight.w400,
        color: _lightTextPrimary,
      ),
      displaySmall: TextStyle(
        fontSize: 36,
        fontWeight: FontWeight.w400,
        color: _lightTextPrimary,
      ),
      headlineLarge: TextStyle(
        fontSize: 32,
        fontWeight: FontWeight.w600,
        color: _lightTextPrimary,
        letterSpacing: 0.15,
      ),
      headlineMedium: TextStyle(
        fontSize: 28,
        fontWeight: FontWeight.w600,
        color: _lightTextPrimary,
        letterSpacing: 0.15,
      ),
      headlineSmall: TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w600,
        color: _lightTextPrimary,
        letterSpacing: 0.15,
      ),
      titleLarge: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w600,
        color: _lightTextPrimary,
        letterSpacing: 0.15,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w500,
        color: _lightTextPrimary,
        letterSpacing: 0.15,
      ),
      titleSmall: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: _lightTextPrimary,
        letterSpacing: 0.1,
      ),
      bodyLarge: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        color: _lightTextPrimary,
        letterSpacing: 0.5,
      ),
      bodyMedium: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: _lightTextSecondary,
        letterSpacing: 0.25,
      ),
      bodySmall: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: _lightTextTertiary,
        letterSpacing: 0.4,
      ),
      labelLarge: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: _lightTextPrimary,
        letterSpacing: 0.1,
      ),
      labelMedium: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: _lightTextSecondary,
        letterSpacing: 0.5,
      ),
      labelSmall: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w500,
        color: _lightTextTertiary,
        letterSpacing: 0.5,
      ),
    ),

    // Input Decoration Theme
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: _lightSurfaceVariant,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: _lightOutline, width: 1),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: _lightOutline, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: _primaryLight, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: _errorLight, width: 1),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: _errorLight, width: 2),
      ),
      hintStyle: const TextStyle(color: _lightTextTertiary, fontSize: 14),
      labelStyle: const TextStyle(color: _lightTextSecondary, fontSize: 14),
      errorStyle: const TextStyle(color: _errorLight, fontSize: 12),
    ),

    // Icon Theme
    iconTheme: const IconThemeData(
      color: _lightTextPrimary,
      size: 24,
    ),

    // Divider Theme
    dividerTheme: const DividerThemeData(
      color: _lightOutlineVariant,
      space: 1,
      thickness: 1,
    ),

    // Bottom Sheet Theme
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: _lightSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      surfaceTintColor: Colors.transparent,
      elevation: 8,
    ),

    dialogTheme: DialogThemeData(
      backgroundColor: _lightSurface,
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      surfaceTintColor: Colors.transparent,
      titleTextStyle: const TextStyle(
        color: _lightTextPrimary,
        fontSize: 24,
        fontWeight: FontWeight.w600,
      ),
      contentTextStyle: const TextStyle(
        color: _lightTextSecondary,
        fontSize: 14,
        fontWeight: FontWeight.w400,
      ),
    ),

    snackBarTheme: SnackBarThemeData(
      backgroundColor: _lightSurfaceVariant,
      contentTextStyle: const TextStyle(color: _lightTextPrimary),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      elevation: 4,
    ),

    popupMenuTheme: PopupMenuThemeData(
      color: _lightSurface,
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
    ),

    // Button Themes
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: _primaryLight,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.1,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: _primaryLight,
        side: const BorderSide(color: _lightOutline),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.1,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: _primaryLight,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.1,
        ),
      ),
    ),

    // Navigation Bar Theme
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: _lightSurface,
      indicatorColor: const Color(0xFFE9F0FF),
      iconTheme: MaterialStateProperty.resolveWith((states) {
        if (states.contains(MaterialState.selected)) {
          return const IconThemeData(color: _primaryLight, size: 28);
        }
        return const IconThemeData(color: _lightTextTertiary, size: 24);
      }),
      labelTextStyle: MaterialStateProperty.resolveWith((states) {
        if (states.contains(MaterialState.selected)) {
          return const TextStyle(
            color: _lightTextPrimary,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          );
        }
        return const TextStyle(
          color: _lightTextSecondary,
          fontSize: 12,
          fontWeight: FontWeight.w400,
        );
      }),
    ),
  );

  // ============ DARK THEME ============
  static ThemeData darkTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: const ColorScheme(
      brightness: Brightness.dark,
      primary: _primaryDark,
      onPrimary: Color(0xFF0B1633),
      primaryContainer: Color(0xFF0E3A8D),
      onPrimaryContainer: _primaryDark,
      secondary: _secondaryDark,
      onSecondary: Color(0xFF003D2B),
      secondaryContainer: Color(0xFF005C43),
      onSecondaryContainer: _secondaryDark,
      tertiary: _tertiaryDark,
      onTertiary: Color(0xFF5A2300),
      tertiaryContainer: Color(0xFF7D3E0A),
      onTertiaryContainer: _tertiaryDark,
      error: Color(0xFFF2B8B5),
      onError: _errorLight,
      errorContainer: Color(0xFF8C1D18),
      onErrorContainer: Color(0xFFF9DEDC),
      outline: _darkOutline,
      outlineVariant: _darkOutlineVariant,
      background: _darkBg,
      onBackground: _darkTextPrimary,
      surface: _darkSurface,
      onSurface: _darkTextPrimary,
      surfaceVariant: _darkSurfaceVariant,
      onSurfaceVariant: _darkTextSecondary,
      scrim: Colors.black,
      inverseSurface: _lightSurface,
      onInverseSurface: _lightTextPrimary,
      inversePrimary: _primaryLight,
      shadow: Color(0x0D000000),
    ),
    scaffoldBackgroundColor: _darkBg,
    canvasColor: _darkSurface,

    // Card Theme
    cardTheme: CardThemeData(
      color: const Color(0xFFF5F5F5),
      shadowColor: const Color(0x1A000000),
      elevation: 1,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFFE0E4F0)),
      ),
    ),

    // AppBar Theme
    appBarTheme: AppBarTheme(
      backgroundColor: _darkSurface,
      foregroundColor: _darkTextPrimary,
      elevation: 1,
      surfaceTintColor: Colors.transparent,
      shadowColor: const Color(0x1A000000),
      centerTitle: false,
      titleTextStyle: const TextStyle(
        color: _darkTextPrimary,
        fontSize: 20,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.15,
      ),
    ),

    // Text Theme
    textTheme: const TextTheme(
      displayLarge: TextStyle(
        fontSize: 57,
        fontWeight: FontWeight.w400,
        color: _darkTextPrimary,
        letterSpacing: -0.25,
      ),
      displayMedium: TextStyle(
        fontSize: 45,
        fontWeight: FontWeight.w400,
        color: _darkTextPrimary,
      ),
      displaySmall: TextStyle(
        fontSize: 36,
        fontWeight: FontWeight.w400,
        color: _darkTextPrimary,
      ),
      headlineLarge: TextStyle(
        fontSize: 32,
        fontWeight: FontWeight.w600,
        color: _darkTextPrimary,
        letterSpacing: 0.15,
      ),
      headlineMedium: TextStyle(
        fontSize: 28,
        fontWeight: FontWeight.w600,
        color: _darkTextPrimary,
        letterSpacing: 0.15,
      ),
      headlineSmall: TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w600,
        color: _darkTextPrimary,
        letterSpacing: 0.15,
      ),
      titleLarge: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w600,
        color: _darkTextPrimary,
        letterSpacing: 0.15,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w500,
        color: _darkTextPrimary,
        letterSpacing: 0.15,
      ),
      titleSmall: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: _darkTextPrimary,
        letterSpacing: 0.1,
      ),
      bodyLarge: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        color: _darkTextPrimary,
        letterSpacing: 0.5,
      ),
      bodyMedium: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: _darkTextSecondary,
        letterSpacing: 0.25,
      ),
      bodySmall: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: _darkTextTertiary,
        letterSpacing: 0.4,
      ),
      labelLarge: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: _darkTextPrimary,
        letterSpacing: 0.1,
      ),
      labelMedium: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: _darkTextSecondary,
        letterSpacing: 0.5,
      ),
      labelSmall: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w500,
        color: _darkTextTertiary,
        letterSpacing: 0.5,
      ),
    ),

    // Input Decoration Theme
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: _darkSurfaceVariant,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _darkOutline, width: 1),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _darkOutline, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _primaryDark, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFF2B8B5), width: 1),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFF2B8B5), width: 2),
      ),
      hintStyle: const TextStyle(color: _darkTextTertiary, fontSize: 14),
      labelStyle: const TextStyle(color: _darkTextSecondary, fontSize: 14),
      errorStyle: const TextStyle(color: Color(0xFFF2B8B5), fontSize: 12),
    ),

    // Icon Theme
    iconTheme: const IconThemeData(
      color: _darkTextPrimary,
      size: 24,
    ),

    // Divider Theme
    dividerTheme: const DividerThemeData(
      color: _darkOutlineVariant,
      space: 1,
      thickness: 1,
    ),

    // Bottom Sheet Theme
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: _darkSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      surfaceTintColor: Colors.transparent,
      elevation: 8,
    ),

    dialogTheme: DialogThemeData(
      backgroundColor: _darkSurface,
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      surfaceTintColor: Colors.transparent,
      titleTextStyle: const TextStyle(
        color: _darkTextPrimary,
        fontSize: 24,
        fontWeight: FontWeight.w600,
      ),
      contentTextStyle: const TextStyle(
        color: _darkTextSecondary,
        fontSize: 14,
        fontWeight: FontWeight.w400,
      ),
    ),

    // Button Themes
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: _primaryDark,
        foregroundColor: const Color(0xFF0B1633),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.1,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: _primaryDark,
        side: const BorderSide(color: _darkOutline),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.1,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: _primaryDark,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        textStyle: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.1,
        ),
      ),
    ),

    // Navigation Bar Theme
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: _darkSurface,
      indicatorColor: const Color(0xFF0E3A8D),
      iconTheme: MaterialStateProperty.resolveWith((states) {
        if (states.contains(MaterialState.selected)) {
          return const IconThemeData(color: _primaryDark, size: 28);
        }
        return const IconThemeData(color: _darkTextTertiary, size: 24);
      }),
      labelTextStyle: MaterialStateProperty.resolveWith((states) {
        if (states.contains(MaterialState.selected)) {
          return const TextStyle(
            color: _darkTextPrimary,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          );
        }
        return const TextStyle(
          color: _darkTextSecondary,
          fontSize: 12,
          fontWeight: FontWeight.w400,
        );
      }),
    ),
  );
}
