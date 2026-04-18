import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

class AppTheme {
  // Theme layout measurements
  static const double spacing8 = 8.0;
  static const double screenPadding = 20.0;
  static const double sectionGap = 20.0;
  static const double radiusCard = 16.0;
  static const double radiusButton = 16.0;
  static const double radiusFloatingButton = 32.0;

  static ThemeData get lightTheme => ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        colorScheme: const ColorScheme.light(
          primary: Color(0xFF6BC4B8),
          secondary: Color(0xFFFF8A7A),
          surface: Color(0xFFF7F9F9), // Expanded from user's Color(0xFFF7F9)
          onPrimary: Colors.white,
          onSurface: Color(0xFF2E2E2E), // Expanded from user's Color(0xFF2E2E)
        ),
        scaffoldBackgroundColor: const Color(0xFFFFFFFF),
        textTheme: GoogleFonts.interTextTheme().copyWith(
          displayLarge: GoogleFonts.poppins(
            fontWeight: FontWeight.w700,
            fontSize: 28,
            color: const Color(0xFF2E2E2E),
          ),
          titleLarge: GoogleFonts.poppins(
            fontWeight: FontWeight.w600,
            fontSize: 22,
            color: const Color(0xFF2E2E2E),
          ),
          bodyMedium: GoogleFonts.inter(
            fontWeight: FontWeight.w400,
            fontSize: 15,
            color: const Color(0xFF2E2E2E),
          ),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFFFFFFF),
          foregroundColor: Color(0xFF2E2E2E),
          elevation: 0,
          centerTitle: true,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF6BC4B8),
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(radiusButton),
            ),
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          ),
        ),
        cardTheme: CardThemeData(
          color: const Color(0xFFF7F9F9),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusCard),
            side: const BorderSide(color: Color(0xFFE5E7EB), width: 0.5),
          ),
          margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
        ),
      );

  static ThemeData get darkTheme => ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF6BC4B8),
          secondary: Color(0xFFFF8A7A),
          surface: Color(0xFF252B31),
          onSurface: Color(0xFFE8ECEF),
        ),
        scaffoldBackgroundColor: const Color(0xFF1A1F23),
        textTheme: GoogleFonts.interTextTheme(ThemeData.dark().textTheme).copyWith(
          displayLarge: GoogleFonts.poppins(
            fontWeight: FontWeight.w700,
            fontSize: 28,
            color: const Color(0xFFE8ECEF),
          ),
          titleLarge: GoogleFonts.poppins(
            fontWeight: FontWeight.w600,
            fontSize: 22,
            color: const Color(0xFFE8ECEF),
          ),
          bodyMedium: GoogleFonts.inter(
            fontWeight: FontWeight.w400,
            fontSize: 15,
            color: const Color(0xFFE8ECEF),
          ),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF1A1F23),
          foregroundColor: Color(0xFFE8ECEF),
          elevation: 0,
          centerTitle: true,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF6BC4B8),
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(radiusButton),
            ),
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          ),
        ),
        cardTheme: CardThemeData(
          color: const Color(0xFF252B31),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusCard),
            side: BorderSide(color: const Color(0xFFE8ECEF).withValues(alpha: 0.1)),
          ),
          margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
        ),
      );

  // Missing styles required for build stability
  static TextStyle get h1 => GoogleFonts.poppins(
        fontSize: 24,
        fontWeight: FontWeight.bold,
        color: AppColors.textPrimary,
      );
  static TextStyle get body => GoogleFonts.inter(
        fontSize: 14,
        height: 1.5,
        color: AppColors.textPrimary,
      );
  static TextStyle get caption => GoogleFonts.inter(
        fontSize: 12,
        color: AppColors.textSecondary,
      );
  static TextStyle get sectionTitle => GoogleFonts.poppins(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
      );
}

