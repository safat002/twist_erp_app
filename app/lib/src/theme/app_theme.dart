import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Twist ERP Design Tokens - Matching Django Frontend (themes.ts)
///
/// Light and Dark theme colors synchronized with the web frontend
class TwistColors {
  // Light Theme Colors
  static const lightBackground = Color(0xFFF8FAFC);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightSurfaceRaised = Color(0xFFF1F5F9);
  static const lightBorder = Color(0xFFE2E8F0);
  static const lightBorderStrong = Color(0xFFCBD5E1);
  static const lightTextPrimary = Color(0xFF0F172A);
  static const lightTextSecondary = Color(0xFF475569);
  static const lightTextMuted = Color(0xFF94A3B8);
  static const lightPrimary = Color(0xFF3B82F6);
  static const lightPrimaryHover = Color(0xFF2563EB);
  static const lightPrimaryLight = Color(0xFFDBEAFE);
  static const lightAccent = Color(0xFF8B5CF6);
  static const lightAccentLight = Color(0xFFEDE9FE);

  // Dark Theme Colors
  static const darkBackground = Color(0xFF0F172A);
  static const darkSurface = Color(0xFF1E293B);
  static const darkSurfaceRaised = Color(0xFF334155);
  static const darkBorder = Color(0x14FFFFFF); // rgba(255, 255, 255, 0.08)
  static const darkBorderStrong = Color(0x24FFFFFF); // rgba(255, 255, 255, 0.14)
  static const darkTextPrimary = Color(0xFFF1F5F9);
  static const darkTextSecondary = Color(0xFFCBD5E1);
  static const darkTextMuted = Color(0xFF94A3B8);
  static const darkPrimary = Color(0xFF60A5FA);
  static const darkPrimaryHover = Color(0xFF3B82F6);
  static const darkPrimaryLight = Color(0x1F60A5FA); // rgba(96, 165, 250, 0.12)
  static const darkAccent = Color(0xFFA78BFA);
  static const darkAccentLight = Color(0x1FA78BFA); // rgba(167, 139, 250, 0.12)

  // Semantic Colors (shared)
  static const success = Color(0xFF10B981);
  static const successLight = Color(0xFFD1FAE5);
  static const warning = Color(0xFFF59E0B);
  static const warningLight = Color(0xFFFEF3C7);
  static const danger = Color(0xFFEF4444);
  static const dangerLight = Color(0xFFFEE2E2);
  static const info = Color(0xFF06B6D4);
  static const infoLight = Color(0xFFCFFAFE);
}

/// Build the light theme matching Django frontend
ThemeData buildAppTheme() {
  return buildLightTheme();
}

/// Build light theme
ThemeData buildLightTheme() {
  final base = ThemeData.light(useMaterial3: true);
  final textTheme = GoogleFonts.interTextTheme(base.textTheme);

  return base.copyWith(
    colorScheme: ColorScheme.light(
      primary: TwistColors.lightPrimary,
      onPrimary: Colors.white,
      primaryContainer: TwistColors.lightPrimaryLight,
      onPrimaryContainer: TwistColors.lightPrimary,
      secondary: TwistColors.lightAccent,
      onSecondary: Colors.white,
      secondaryContainer: TwistColors.lightAccentLight,
      onSecondaryContainer: TwistColors.lightAccent,
      surface: TwistColors.lightSurface,
      onSurface: TwistColors.lightTextPrimary,
      surfaceContainerHighest: TwistColors.lightSurfaceRaised,
      error: TwistColors.danger,
      onError: Colors.white,
      errorContainer: TwistColors.dangerLight,
      outline: TwistColors.lightBorder,
      outlineVariant: TwistColors.lightBorderStrong,
    ),
    textTheme: textTheme.copyWith(
      displayLarge: textTheme.displayLarge?.copyWith(
        color: TwistColors.lightTextPrimary,
        fontWeight: FontWeight.w700,
      ),
      displayMedium: textTheme.displayMedium?.copyWith(
        color: TwistColors.lightTextPrimary,
        fontWeight: FontWeight.w600,
      ),
      headlineLarge: textTheme.headlineLarge?.copyWith(
        color: TwistColors.lightTextPrimary,
        fontWeight: FontWeight.w600,
        fontSize: 28,
      ),
      headlineMedium: textTheme.headlineMedium?.copyWith(
        color: TwistColors.lightTextPrimary,
        fontWeight: FontWeight.w600,
        fontSize: 24,
      ),
      headlineSmall: textTheme.headlineSmall?.copyWith(
        color: TwistColors.lightTextPrimary,
        fontWeight: FontWeight.w600,
        fontSize: 20,
      ),
      titleLarge: textTheme.titleLarge?.copyWith(
        color: TwistColors.lightTextPrimary,
        fontWeight: FontWeight.w600,
        fontSize: 18,
      ),
      titleMedium: textTheme.titleMedium?.copyWith(
        color: TwistColors.lightTextPrimary,
        fontWeight: FontWeight.w500,
        fontSize: 16,
      ),
      bodyLarge: textTheme.bodyLarge?.copyWith(
        color: TwistColors.lightTextPrimary,
        fontSize: 16,
      ),
      bodyMedium: textTheme.bodyMedium?.copyWith(
        color: TwistColors.lightTextSecondary,
        fontSize: 14,
      ),
      bodySmall: textTheme.bodySmall?.copyWith(
        color: TwistColors.lightTextMuted,
        fontSize: 12,
      ),
      labelLarge: textTheme.labelLarge?.copyWith(
        color: TwistColors.lightTextPrimary,
        fontWeight: FontWeight.w500,
        fontSize: 14,
      ),
    ),
    scaffoldBackgroundColor: TwistColors.lightBackground,
    appBarTheme: AppBarTheme(
      centerTitle: false,
      backgroundColor: TwistColors.lightSurface,
      elevation: 0,
      scrolledUnderElevation: 1,
      foregroundColor: TwistColors.lightTextPrimary,
      titleTextStyle: GoogleFonts.inter(
        color: TwistColors.lightTextPrimary,
        fontSize: 18,
        fontWeight: FontWeight.w600,
      ),
      iconTheme: const IconThemeData(
        color: TwistColors.lightTextSecondary,
      ),
    ),
    cardTheme: CardThemeData(
      color: TwistColors.lightSurface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: TwistColors.lightBorder),
      ),
      margin: EdgeInsets.zero,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: TwistColors.lightSurface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: TwistColors.lightBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: TwistColors.lightBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: TwistColors.lightPrimary, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: TwistColors.danger),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: TwistColors.danger, width: 2),
      ),
      labelStyle: GoogleFonts.inter(
        color: TwistColors.lightTextSecondary,
        fontSize: 14,
      ),
      hintStyle: GoogleFonts.inter(
        color: TwistColors.lightTextMuted,
        fontSize: 14,
      ),
      prefixIconColor: TwistColors.lightTextMuted,
      suffixIconColor: TwistColors.lightTextMuted,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: TwistColors.lightPrimary,
        foregroundColor: Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
        minimumSize: const Size(double.infinity, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: GoogleFonts.inter(
          fontSize: 16,
          fontWeight: FontWeight.w500,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: TwistColors.lightPrimary,
        side: const BorderSide(color: TwistColors.lightBorder),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
        minimumSize: const Size(double.infinity, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: GoogleFonts.inter(
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: TwistColors.lightPrimary,
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
        textStyle: GoogleFonts.inter(
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: TwistColors.lightTextSecondary,
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: TwistColors.lightSurfaceRaised,
      labelStyle: GoogleFonts.inter(
        color: TwistColors.lightTextSecondary,
        fontSize: 12,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
      ),
      side: BorderSide.none,
    ),
    dividerTheme: const DividerThemeData(
      color: TwistColors.lightBorder,
      thickness: 1,
      space: 1,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: TwistColors.lightTextPrimary,
      contentTextStyle: GoogleFonts.inter(
        color: TwistColors.lightSurface,
        fontSize: 14,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      behavior: SnackBarBehavior.floating,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: TwistColors.lightSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: TwistColors.lightSurface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      titleTextStyle: GoogleFonts.inter(
        color: TwistColors.lightTextPrimary,
        fontSize: 18,
        fontWeight: FontWeight.w600,
      ),
    ),
    dropdownMenuTheme: DropdownMenuThemeData(
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: TwistColors.lightSurface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: TwistColors.lightBorder),
        ),
      ),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: TwistColors.lightPrimary,
    ),
  );
}

/// Build dark theme
ThemeData buildDarkTheme() {
  final base = ThemeData.dark(useMaterial3: true);
  final textTheme = GoogleFonts.interTextTheme(base.textTheme);

  return base.copyWith(
    colorScheme: ColorScheme.dark(
      primary: TwistColors.darkPrimary,
      onPrimary: TwistColors.darkBackground,
      primaryContainer: TwistColors.darkPrimaryLight,
      onPrimaryContainer: TwistColors.darkPrimary,
      secondary: TwistColors.darkAccent,
      onSecondary: TwistColors.darkBackground,
      secondaryContainer: TwistColors.darkAccentLight,
      onSecondaryContainer: TwistColors.darkAccent,
      surface: TwistColors.darkSurface,
      onSurface: TwistColors.darkTextPrimary,
      surfaceContainerHighest: TwistColors.darkSurfaceRaised,
      error: TwistColors.danger,
      onError: Colors.white,
      outline: TwistColors.darkBorder,
      outlineVariant: TwistColors.darkBorderStrong,
    ),
    textTheme: textTheme.copyWith(
      displayLarge: textTheme.displayLarge?.copyWith(
        color: TwistColors.darkTextPrimary,
        fontWeight: FontWeight.w700,
      ),
      displayMedium: textTheme.displayMedium?.copyWith(
        color: TwistColors.darkTextPrimary,
        fontWeight: FontWeight.w600,
      ),
      headlineLarge: textTheme.headlineLarge?.copyWith(
        color: TwistColors.darkTextPrimary,
        fontWeight: FontWeight.w600,
        fontSize: 28,
      ),
      headlineMedium: textTheme.headlineMedium?.copyWith(
        color: TwistColors.darkTextPrimary,
        fontWeight: FontWeight.w600,
        fontSize: 24,
      ),
      headlineSmall: textTheme.headlineSmall?.copyWith(
        color: TwistColors.darkTextPrimary,
        fontWeight: FontWeight.w600,
        fontSize: 20,
      ),
      titleLarge: textTheme.titleLarge?.copyWith(
        color: TwistColors.darkTextPrimary,
        fontWeight: FontWeight.w600,
        fontSize: 18,
      ),
      titleMedium: textTheme.titleMedium?.copyWith(
        color: TwistColors.darkTextPrimary,
        fontWeight: FontWeight.w500,
        fontSize: 16,
      ),
      bodyLarge: textTheme.bodyLarge?.copyWith(
        color: TwistColors.darkTextPrimary,
        fontSize: 16,
      ),
      bodyMedium: textTheme.bodyMedium?.copyWith(
        color: TwistColors.darkTextSecondary,
        fontSize: 14,
      ),
      bodySmall: textTheme.bodySmall?.copyWith(
        color: TwistColors.darkTextMuted,
        fontSize: 12,
      ),
      labelLarge: textTheme.labelLarge?.copyWith(
        color: TwistColors.darkTextPrimary,
        fontWeight: FontWeight.w500,
        fontSize: 14,
      ),
    ),
    scaffoldBackgroundColor: TwistColors.darkBackground,
    appBarTheme: AppBarTheme(
      centerTitle: false,
      backgroundColor: TwistColors.darkSurface,
      elevation: 0,
      scrolledUnderElevation: 1,
      foregroundColor: TwistColors.darkTextPrimary,
      titleTextStyle: GoogleFonts.inter(
        color: TwistColors.darkTextPrimary,
        fontSize: 18,
        fontWeight: FontWeight.w600,
      ),
      iconTheme: const IconThemeData(
        color: TwistColors.darkTextSecondary,
      ),
    ),
    cardTheme: CardThemeData(
      color: TwistColors.darkSurface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: TwistColors.darkBorder),
      ),
      margin: EdgeInsets.zero,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: TwistColors.darkSurfaceRaised,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: TwistColors.darkBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: TwistColors.darkBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: TwistColors.darkPrimary, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: TwistColors.danger),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: TwistColors.danger, width: 2),
      ),
      labelStyle: GoogleFonts.inter(
        color: TwistColors.darkTextSecondary,
        fontSize: 14,
      ),
      hintStyle: GoogleFonts.inter(
        color: TwistColors.darkTextMuted,
        fontSize: 14,
      ),
      prefixIconColor: TwistColors.darkTextMuted,
      suffixIconColor: TwistColors.darkTextMuted,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: TwistColors.darkPrimary,
        foregroundColor: TwistColors.darkBackground,
        elevation: 0,
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
        minimumSize: const Size(double.infinity, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: GoogleFonts.inter(
          fontSize: 16,
          fontWeight: FontWeight.w500,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: TwistColors.darkPrimary,
        side: const BorderSide(color: TwistColors.darkBorder),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
        minimumSize: const Size(double.infinity, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: GoogleFonts.inter(
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: TwistColors.darkPrimary,
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
        textStyle: GoogleFonts.inter(
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: TwistColors.darkTextSecondary,
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: TwistColors.darkSurfaceRaised,
      labelStyle: GoogleFonts.inter(
        color: TwistColors.darkTextSecondary,
        fontSize: 12,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
      ),
      side: BorderSide.none,
    ),
    dividerTheme: const DividerThemeData(
      color: TwistColors.darkBorder,
      thickness: 1,
      space: 1,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: TwistColors.darkSurface,
      contentTextStyle: GoogleFonts.inter(
        color: TwistColors.darkTextPrimary,
        fontSize: 14,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      behavior: SnackBarBehavior.floating,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: TwistColors.darkSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: TwistColors.darkSurface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      titleTextStyle: GoogleFonts.inter(
        color: TwistColors.darkTextPrimary,
        fontSize: 18,
        fontWeight: FontWeight.w600,
      ),
    ),
    dropdownMenuTheme: DropdownMenuThemeData(
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: TwistColors.darkSurfaceRaised,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: TwistColors.darkBorder),
        ),
      ),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: TwistColors.darkPrimary,
    ),
  );
}
