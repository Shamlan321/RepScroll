import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// RepScroll Design System
/// Based on the React design inspiration
class AppTheme {
  // Color Palette
  static const Color primaryBackground = Color(0xFF000000); // Pitch black
  static const Color secondaryBackground = Color(0xFF0A0A0A); // Near black
  static const Color cardBackground = Color(0xFF1A1A1A); // Dark gray
  static const Color borderGray = Color(0xFF2A2A2A); // Border gray
  
  // Accent Colors
  static const Color primaryAccent = Color(0xFF00D9FF); // Cyan/Blue
  static const Color primaryAccentHover = Color(0xFF00B8DD); // Darker cyan
  static const Color successGreen = Color(0xFF39FF14); // Lime green
  static const Color warningOrange = Color(0xFFFF9500); // Orange
  static const Color dangerRed = Color(0xFFFF4444); // Red
  
  // Text Colors
  static const Color textWhite = Color(0xFFFFFFFF);
  static const Color textGray300 = Color(0xFFD1D5DB); // Gray-300
  static const Color textGray400 = Color(0xFF9CA3AF); // Gray-400
  static const Color textGray500 = Color(0xFF6B7280); // Gray-500
  static const Color textBlack = Color(0xFF000000);
  
  // Gradients
  static const LinearGradient welcomeGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xFF000000), // Pitch black
      Color(0xFF000000), // Pitch black
      Color(0xFF1A0033), // Deep purple
    ],
    stops: [0.0, 0.7, 1.0],
  );
  
  static const LinearGradient progressGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF00D9FF),
      Color(0xFF0080FF),
    ],
  );
  
  static const LinearGradient streakGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFFFF9500),
      Color(0xFFFF4444),
    ],
  );
  
  // Shadows
  static List<BoxShadow> get primaryGlow => [
    BoxShadow(
      color: primaryAccent.withOpacity(0.3),
      blurRadius: 20,
      spreadRadius: 0,
    ),
  ];
  
  static List<BoxShadow> get orangeGlow => [
    BoxShadow(
      color: warningOrange.withOpacity(0.4),
      blurRadius: 20,
      spreadRadius: 0,
    ),
  ];
  
  static List<BoxShadow> get cardShadow => [
    BoxShadow(
      color: Colors.black.withOpacity(0.3),
      blurRadius: 10,
      offset: const Offset(0, 4),
    ),
  ];
  
  // Border Radius
  static const double radius2xl = 16.0; // rounded-2xl
  static const double radius3xl = 24.0; // rounded-3xl
  static const double radiusXl = 12.0; // rounded-xl
  static const double radiusMd = 8.0; // rounded-md
  
  // Spacing
  static const double spacing1 = 4.0;
  static const double spacing2 = 8.0;
  static const double spacing3 = 12.0;
  static const double spacing4 = 16.0;
  static const double spacing6 = 24.0;
  static const double spacing8 = 32.0;
  static const double spacing12 = 48.0;
  static const double spacing16 = 64.0;
  
  // Typography
  static TextStyle get heading1 => GoogleFonts.raleway(
    fontSize: 60,
    fontWeight: FontWeight.w800,
    color: textWhite,
    letterSpacing: -0.5,
  );
  
  static TextStyle get heading2 => GoogleFonts.raleway(
    fontSize: 40,
    fontWeight: FontWeight.w800,
    color: textWhite,
  );
  
  static TextStyle get heading3 => GoogleFonts.raleway(
    fontSize: 30,
    fontWeight: FontWeight.w800,
    color: textWhite,
  );
  
  static TextStyle get heading4 => GoogleFonts.raleway(
    fontSize: 24,
    fontWeight: FontWeight.w800,
    color: textWhite,
  );
  
  static TextStyle get bodyLarge => GoogleFonts.raleway(
    fontSize: 20,
    fontWeight: FontWeight.w600,
    color: textGray400,
  );
  
  static TextStyle get bodyMedium => GoogleFonts.raleway(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: textGray400,
  );
  
  static TextStyle get bodySmall => GoogleFonts.raleway(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: textGray400,
  );
  
  static TextStyle get labelLarge => GoogleFonts.raleway(
    fontSize: 18,
    fontWeight: FontWeight.w700,
    color: textBlack,
  );
  
  static TextStyle get labelMedium => GoogleFonts.raleway(
    fontSize: 16,
    fontWeight: FontWeight.w700,
    color: textBlack,
  );
  
  static TextStyle get labelSmall => GoogleFonts.raleway(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: textGray400,
  );
  
  // Button Styles
  static ButtonStyle get primaryButtonStyle => ButtonStyle(
    backgroundColor: WidgetStateProperty.all(primaryAccent),
    foregroundColor: WidgetStateProperty.all(textBlack),
    padding: WidgetStateProperty.all(
      const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
    ),
    shape: WidgetStateProperty.all(
      RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius2xl),
      ),
    ),
    elevation: WidgetStateProperty.all(0),
    shadowColor: WidgetStateProperty.all(primaryAccent.withOpacity(0.3)),
  );
  
  static ButtonStyle get primaryButtonStyleLarge => ButtonStyle(
    backgroundColor: WidgetStateProperty.all(primaryAccent),
    foregroundColor: WidgetStateProperty.all(textBlack),
    padding: WidgetStateProperty.all(
      const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
    ),
    shape: WidgetStateProperty.all(
      RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius2xl),
      ),
    ),
    elevation: WidgetStateProperty.all(0),
    shadowColor: WidgetStateProperty.all(primaryAccent.withOpacity(0.3)),
  );
  
  static ButtonStyle get outlineButtonStyle => ButtonStyle(
    backgroundColor: WidgetStateProperty.all(Colors.transparent),
    foregroundColor: WidgetStateProperty.all(textGray400),
    side: WidgetStateProperty.all(
      const BorderSide(color: cardBackground, width: 2),
    ),
    padding: WidgetStateProperty.all(
      const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
    ),
    shape: WidgetStateProperty.all(
      RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius2xl),
      ),
    ),
  );
  
  static ButtonStyle get ghostButtonStyle => ButtonStyle(
    backgroundColor: WidgetStateProperty.all(Colors.transparent),
    foregroundColor: WidgetStateProperty.all(textWhite),
    padding: WidgetStateProperty.all(const EdgeInsets.all(12)),
    shape: WidgetStateProperty.all(
      RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radiusMd),
      ),
    ),
  );
  
  // Card Style
  static BoxDecoration get cardDecoration => BoxDecoration(
    color: cardBackground,
    borderRadius: BorderRadius.circular(radius2xl),
    boxShadow: cardShadow,
  );
  
  // Icon Container Style
  static BoxDecoration get iconContainerDecoration => BoxDecoration(
    color: primaryAccent.withOpacity(0.1),
    borderRadius: BorderRadius.circular(radiusXl),
  );
  
  static BoxDecoration get successIconContainerDecoration => BoxDecoration(
    color: successGreen.withOpacity(0.1),
    borderRadius: BorderRadius.circular(radiusXl),
  );
  
  // Badge Style
  static BoxDecoration get successBadgeDecoration => BoxDecoration(
    color: successGreen.withOpacity(0.1),
    border: Border.all(color: successGreen, width: 2),
    borderRadius: BorderRadius.circular(radius2xl),
  );
  
  static BoxDecoration get warningBadgeDecoration => BoxDecoration(
    color: warningOrange,
    borderRadius: BorderRadius.circular(radius2xl),
    boxShadow: orangeGlow,
  );
  
  static BoxDecoration get dangerBadgeDecoration => BoxDecoration(
    color: dangerRed.withOpacity(0.2),
    borderRadius: BorderRadius.circular(radius3xl),
  );
  
  // Get Material Theme
  static ThemeData get darkTheme => ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: primaryBackground,
    colorScheme: const ColorScheme.dark(
      primary: primaryAccent,
      secondary: successGreen,
      surface: cardBackground,
      error: dangerRed,
      onPrimary: textBlack,
      onSecondary: textBlack,
      onSurface: textWhite,
      onError: textWhite,
    ),
    textTheme: TextTheme(
      displayLarge: heading1,
      displayMedium: heading2,
      displaySmall: heading3,
      headlineMedium: heading4,
      bodyLarge: bodyLarge,
      bodyMedium: bodyMedium,
      bodySmall: bodySmall,
      labelLarge: labelLarge,
      labelMedium: labelMedium,
      labelSmall: labelSmall,
    ),
    fontFamily: GoogleFonts.raleway().fontFamily,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      iconTheme: IconThemeData(color: textWhite),
    ),
    cardTheme: CardThemeData(
      color: cardBackground,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius2xl),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: primaryButtonStyle,
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: outlineButtonStyle,
    ),
    textButtonTheme: TextButtonThemeData(
      style: ghostButtonStyle,
    ),
  );
}

