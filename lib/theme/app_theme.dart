import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Colors
  static const Color background = Color(0xFF020617); // Slate-950
  static const Color surface = Color(0xFF0F172A); // Slate-900
  static const Color surfaceHighlight = Color(0xFF1E293B); // Slate-800
  
  static const Color primary = Color(0xFF06B6D4); // Cyan-500
  static const Color secondary = Color(0xFF9333EA); // Purple-600
  static const Color accent = Color(0xFFF97316); // Orange-500
  static const Color success = Color(0xFF22C55E); // Green-500
  static const Color error = Color(0xFFEF4444); // Red-500
  
  static const Color textPrimary = Colors.white;
  static const Color textSecondary = Color(0xFF94A3B8); // Slate-400
  static const Color textDim = Color(0xFF64748B); // Slate-500

  // Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF06B6D4), Color(0xFF3B82F6)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient purpleGradient = LinearGradient(
    colors: [Color(0xFF9333EA), Color(0xFF4F46E5)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  
  static const LinearGradient glassGradient = LinearGradient(
    colors: [Color(0x1AFFFFFF), Color(0x05FFFFFF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient progressGradient = primaryGradient;

  // Text Styles
  static TextStyle get displayLarge => GoogleFonts.outfit(
    fontSize: 48,
    fontWeight: FontWeight.bold,
    color: textPrimary,
    height: 1.1,
  );

  static TextStyle get displayMedium => GoogleFonts.outfit(
    fontSize: 36,
    fontWeight: FontWeight.bold,
    color: textPrimary,
    height: 1.2,
  );

  static TextStyle get headlineLarge => GoogleFonts.outfit(
    fontSize: 32,
    fontWeight: FontWeight.bold,
    color: textPrimary,
  );

  static TextStyle get headlineMedium => GoogleFonts.outfit(
    fontSize: 24,
    fontWeight: FontWeight.w600,
    color: textPrimary,
  );

  static TextStyle get titleLarge => GoogleFonts.inter(
    fontSize: 20,
    fontWeight: FontWeight.w600,
    color: textPrimary,
  );

  static TextStyle get bodyLarge => GoogleFonts.inter(
    fontSize: 16,
    color: textSecondary,
    height: 1.5,
  );

  static TextStyle get bodyMedium => GoogleFonts.inter(
    fontSize: 14,
    color: textSecondary,
    height: 1.5,
  );

  static TextStyle get labelLarge => GoogleFonts.inter(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: textPrimary,
    letterSpacing: 0.5,
  );

  // Aliases for backward compatibility and convenience
  static const Color primaryAccent = primary;
  static const Color textGray400 = textSecondary;
  static const Color textGray500 = textDim;
  static const Color textBlack = Colors.black;
  static const Color textWhite = Colors.white;
  static const Color cardBackground = surfaceHighlight;
  
  static const double radius3xl = 24.0;
  static const double radius2xl = 16.0;
  
  static const double spacing2 = 8.0;
  static const double spacing4 = 16.0;
  static const double spacing6 = 24.0;
  static const double spacing8 = 32.0;
  static const double spacing12 = 48.0;

  static List<BoxShadow> get primaryGlow => [
    BoxShadow(
      color: primary.withOpacity(0.4),
      blurRadius: 20,
      spreadRadius: 0,
      offset: const Offset(0, 4),
    ),
  ];

  // Text Style Aliases
  static TextStyle get heading1 => displayLarge;
  static TextStyle get heading2 => headlineLarge;
  static TextStyle get heading3 => headlineMedium;
  static TextStyle get heading4 => titleLarge;
  
  static TextStyle get bodySmall => GoogleFonts.inter(
    fontSize: 12,
    color: textSecondary,
    height: 1.5,
  );

  static TextStyle get labelSmall => GoogleFonts.inter(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: textDim,
    letterSpacing: 0.5,
  );

  // Button Styles
  static ButtonStyle get primaryButtonStyleLarge => ElevatedButton.styleFrom(
    backgroundColor: primary,
    foregroundColor: textBlack,
    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius2xl),
    ),
    textStyle: labelLarge.copyWith(fontSize: 16, fontWeight: FontWeight.bold),
    elevation: 0,
  );
  
  static ButtonStyle get ghostButtonStyle => TextButton.styleFrom(
    foregroundColor: textSecondary,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius2xl),
    ),
  );

  static ButtonStyle get outlineButtonStyle => OutlinedButton.styleFrom(
    foregroundColor: textPrimary,
    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius2xl),
    ),
    side: const BorderSide(color: textSecondary),
  );

  // Theme Data
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: background,
      primaryColor: primary,
      colorScheme: const ColorScheme.dark(
        primary: primary,
        secondary: secondary,
        surface: surface,
        background: background,
        error: error,
      ),
      textTheme: TextTheme(
        displayLarge: displayLarge,
        displayMedium: displayMedium,
        headlineLarge: headlineLarge,
        headlineMedium: headlineMedium,
        titleLarge: titleLarge,
        bodyLarge: bodyLarge,
        bodyMedium: bodyMedium,
        labelLarge: labelLarge,
        labelSmall: labelSmall,
      ),
      iconTheme: const IconThemeData(color: textSecondary),
      elevatedButtonTheme: ElevatedButtonThemeData(style: primaryButtonStyleLarge),
    );
  }
}
