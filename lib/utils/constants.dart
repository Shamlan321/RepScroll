import 'package:flutter/material.dart';

/// Constants used across the FitScroll app.
/// Centralizes string literals, durations, and common UI values.
class AppConstants {
  AppConstants._();

  // App
  static const String appName = 'FitScroll';

  // Packages
  static const String instagramPackage = 'com.instagram.android';

  // Defaults
  static const int defaultDailyLimitMinutes = 30;
  static const int pushupSecondsPerRep = 10; // MVP exchange rate

  // Polling intervals
  static const Duration usagePollInterval = Duration(seconds: 1);
}

/// Notification constants for the foreground status notification.
class NotificationConstants {
  NotificationConstants._();

  static const int notificationId = 1;
  static const String channelId = 'fitscroll_monitor';
  static const String channelName = 'FitScroll Monitor';
  static const String channelDescription = 'Shows remaining Instagram time';
}

/// Named route constants used in MaterialApp.
class Routes {
  Routes._();

  static const String onboarding = '/onboarding';
  static const String onboardingPermissions = '/onboarding/permissions';
  static const String onboardingSetup = '/onboarding/setup';
  static const String dashboard = '/dashboard';
  static const String exercise = '/exercise';
  static const String block = '/block';
}

/// Common UI constants for spacing, radii, and colors.
class Ui {
  Ui._();

  static const double cardRadius = 12;
  static const EdgeInsets pagePadding = EdgeInsets.all(16);
}

/// Branded and semantic colors.
class ColorsX {
  ColorsX._();

  static const Color primaryBlue = Color(0xFF2196F3);
  static const Color okGreen = Color(0xFF4CAF50);
  static const Color warnRed = Color(0xFFF44336);
  static const Color darkBg = Color(0xFF0D0D0D);
}