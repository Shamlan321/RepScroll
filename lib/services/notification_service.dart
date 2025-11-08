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

    // Create regular monitoring channel
    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      CHANNEL_ID,
      CHANNEL_NAME,
      description: CHANNEL_DESCRIPTION,
      importance: Importance.low,
      playSound: false,
      enableVibration: false,
    );

    // Create critical channel for time's up notifications
    const AndroidNotificationChannel criticalChannel = AndroidNotificationChannel(
      CRITICAL_CHANNEL_ID,
      CRITICAL_CHANNEL_NAME,
      description: CRITICAL_CHANNEL_DESCRIPTION,
      importance: Importance.high,
      playSound: true,
      enableVibration: true,
      // Use default system sound; remove custom raw resource to avoid errors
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
    required bool instagramActive,
  }) async {
    String content;
    int totalRemainingSeconds = minutesRemaining * 60 + secondsRemaining;

    if (minutesRemaining == 0 && secondsRemaining == 0) {
      content = 'Instagram blocked - Do pushups to unlock! 💪';
    } else if (instagramActive) {
      final timeStr =
          '$minutesRemaining:${secondsRemaining.toString().padLeft(2, '0')}';
      content = 'Instagram: $timeStr remaining ⏱️';
    } else {
      content = 'Instagram time: $minutesRemaining mins remaining';
    }

    // Determine notification color and urgency
    Color notificationColor = totalRemainingSeconds <= 60
        ? const Color.fromARGB(255, 255, 0, 0)
        : const Color.fromARGB(255, 0, 122, 255);

    AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      CHANNEL_ID,
      CHANNEL_NAME,
      channelDescription: CHANNEL_DESCRIPTION,
      importance: totalRemainingSeconds <= 60 ? Importance.high : Importance.low,
      priority: totalRemainingSeconds <= 60 ? Priority.high : Priority.low,
      ongoing: true,
      autoCancel: false,
      playSound: false,
      enableVibration: false,
      onlyAlertOnce: true,
      showWhen: false,
      color: notificationColor,
      colorized: true,
      visibility: NotificationVisibility.public,
      category: AndroidNotificationCategory.status,
      // Make it truly persistent and unskippable
      fullScreenIntent: totalRemainingSeconds <= 30,
      usesChronometer: false,
      when: DateTime.now().millisecondsSinceEpoch,
      showProgress: totalRemainingSeconds <= 300,
      maxProgress: 300,
      progress: totalRemainingSeconds > 300 ? 0 : totalRemainingSeconds,
      indeterminate: false,
    );

    await _notifications.show(
      NOTIFICATION_ID,
      'FitScroll Active',
      content,
      NotificationDetails(android: androidDetails),
    );
  }

  // Cancel the ongoing// Show critical "Time's Up" notification
  static Future<void> showTimeUpNotification() async {
    AndroidNotificationDetails androidDetails = const AndroidNotificationDetails(
      CRITICAL_CHANNEL_ID,
      CRITICAL_CHANNEL_NAME,
      channelDescription: CRITICAL_CHANNEL_DESCRIPTION,
      importance: Importance.max,
      priority: Priority.max,
      ongoing: true,
      autoCancel: false,
      playSound: true,
      enableVibration: true,
      // Use default system sound; remove custom raw resource to avoid errors
      fullScreenIntent: true,
      usesChronometer: false,
      visibility: NotificationVisibility.public,
      category: AndroidNotificationCategory.alarm,
      color: Color.fromARGB(255, 255, 0, 0),
      colorized: true,
      timeoutAfter: null, // Never timeout
      showWhen: true,
    );

    NotificationDetails notificationDetails = NotificationDetails(android: androidDetails);

    await _notifications.show(
      NOTIFICATION_ID + 1, // Different ID for critical notification
      'Time\'s Up!',
      'Your Instagram time has expired. Do push-ups to earn more time!',
      notificationDetails,
    );
  }

  // Cancel notification
  static Future<void> cancelNotification() async {
    await _notifications.cancel(NOTIFICATION_ID);
    await _notifications.cancel(NOTIFICATION_ID + 1); // Also cancel critical notification
  }
}