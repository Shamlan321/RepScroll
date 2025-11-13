// NotificationService - persistent notification for FitScroll status
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  static const int NOTIFICATION_ID = 1;
  static const String CHANNEL_ID = 'fitscroll_monitor';
  static const String CHANNEL_NAME = 'FitScroll Monitor';
  static const String CHANNEL_DESCRIPTION = 'Shows remaining Instagram time';
  static const String CRITICAL_CHANNEL_ID = 'fitscroll_critical';
  static const String CRITICAL_CHANNEL_NAME = 'FitScroll Critical';
  static const String CRITICAL_CHANNEL_DESCRIPTION = 'Critical notifications for time limits';

  static final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  // Initialize notification service and channel
  static Future<void> initialize() async {
    const AndroidInitializationSettings androidInit =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings initSettings =
        InitializationSettings(android: androidInit);

    await _notifications.initialize(initSettings);

    // Create regular monitoring channel with high importance for unskippable notification
    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      CHANNEL_ID,
      CHANNEL_NAME,
      description: CHANNEL_DESCRIPTION,
      importance: Importance.high, // Changed from low to high for unskippable
      playSound: false,
      enableVibration: false,
    );

    // Create critical channel for time's up notifications (DEPRECATED - not used)
    const AndroidNotificationChannel criticalChannel = AndroidNotificationChannel(
      CRITICAL_CHANNEL_ID,
      CRITICAL_CHANNEL_NAME,
      description: CRITICAL_CHANNEL_DESCRIPTION,
      importance: Importance.high,
      playSound: false, // No sound
      enableVibration: false, // No vibration
    );

    await _notifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);

    await _notifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(criticalChannel);
  }

  // Update notification with current time status and real-time countdown
  static Future<void> updateNotification({
    required int minutesRemaining,
    required int secondsRemaining,
    required bool blockedAppActive,
    String? currentAppName,
  }) async {
    String content;
    int totalRemainingSeconds = minutesRemaining * 60 + secondsRemaining;
    
    // Get app display name (simplified - just use package name for now)
    String appDisplayName = currentAppName ?? 'App';
    // Try to extract readable name from package (e.g., com.instagram.android -> Instagram)
    if (appDisplayName.contains('.')) {
      final parts = appDisplayName.split('.');
      if (parts.isNotEmpty) {
        final lastPart = parts.last;
        appDisplayName = lastPart[0].toUpperCase() + lastPart.substring(1);
      }
    }

    if (minutesRemaining == 0 && secondsRemaining == 0) {
      content = '$appDisplayName blocked - Do pushups to unlock! 💪';
    } else if (blockedAppActive) {
      final timeStr =
          '$minutesRemaining:${secondsRemaining.toString().padLeft(2, '0')}';
      content = '$appDisplayName: $timeStr remaining ⏱️';
    } else {
      content = 'Time remaining: $minutesRemaining mins';
    }

    AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      CHANNEL_ID,
      CHANNEL_NAME,
      channelDescription: CHANNEL_DESCRIPTION,
      importance: Importance.high, // Always high for unskippable
      priority: Priority.high, // Always high for unskippable
      ongoing: true, // Makes notification unskippable
      autoCancel: false, // Prevents auto-cancellation
      playSound: false,
      enableVibration: false,
      onlyAlertOnce: true,
      showWhen: false,
      // Don't use colorized to avoid black text on black background issue
      // Use a lighter accent color instead
      color: totalRemainingSeconds <= 60 
          ? const Color.fromARGB(255, 255, 100, 100) // Light red
          : const Color.fromARGB(255, 100, 150, 255), // Light blue
      colorized: false, // Disable colorized to ensure readable text
      visibility: NotificationVisibility.public,
      category: AndroidNotificationCategory.service, // Changed from status to service for foreground service
      // Make it truly persistent and unskippable
      fullScreenIntent: totalRemainingSeconds <= 30,
      usesChronometer: false,
      when: DateTime.now().millisecondsSinceEpoch,
      showProgress: totalRemainingSeconds <= 300,
      maxProgress: 300,
      progress: totalRemainingSeconds > 300 ? 0 : totalRemainingSeconds,
      indeterminate: false,
      channelShowBadge: false,
    );

    await _notifications.show(
      NOTIFICATION_ID,
      'FitScroll Active',
      content,
      NotificationDetails(android: androidDetails),
    );
  }

  // Cancel the ongoing  // Show critical "Time's Up" notification (DEPRECATED - overlay is shown instead)
  // This method is kept for backward compatibility but should not be called
  static Future<void> showTimeUpNotification() async {
    // Don't show notification - overlay handles this
    // This prevents vibration and notification spam
    print('[NotificationService] showTimeUpNotification called but suppressed (overlay is shown instead)');
  }

  // Cancel notification
  static Future<void> cancelNotification() async {
    await _notifications.cancel(NOTIFICATION_ID);
    await _notifications.cancel(NOTIFICATION_ID + 1); // Also cancel critical notification
  }
}