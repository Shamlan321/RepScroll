import 'dart:async';
import 'package:flutter/services.dart';
import 'native_monitor_service.dart';
import 'blocked_apps_service.dart';
import 'notification_service.dart';
import 'time_bank_manager.dart';

/// AppUsageMonitor — coordinator that fronts the native AppMonitorService.
///
/// Architecture summary:
///   Flutter (Dart)  ──MethodChannel──►  AppMonitorService.kt (Kotlin)
///                   ◄─onTimeUpdated─────  (every second a blocked app is live)
///               ◄─onForegroundAppChanged─  (every time the foreground app switches)
///
/// The heavy lifting (UsageStatsManager polling, time deduction, overlay) all
/// happens inside the native foreground service, which survives when the user
/// is inside Instagram / TikTok. Dart's job is to:
///   1. Start / stop / reconfigure the native service.
///   2. Keep Flutter UI in sync via TimeBankManager when balance changes.
///   3. Update the foreground notification text (nice-to-have).
class AppUsageMonitor {
  static const MethodChannel _overlayChannel =
      MethodChannel('com.repscroll.fun/overlay');

  static Timer? _notificationTimer;
  static bool _running = false;
  static bool _isBlockedAppActive = false;
  static StreamSubscription<Map<String, dynamic>>? _foregroundSub;

  // ─── Public API ────────────────────────────────────────────────────────────

  static bool get isRunning => _running;
  static bool get isBlockedAppActive => _isBlockedAppActive;

  /// Start native monitoring.
  /// Safe to call multiple times — subsequent calls are no-ops if already running.
  static Future<void> start({
    Duration interval = const Duration(seconds: 1),
  }) async {
    if (_running) return;
    _running = true;

    // 1. Start the native Kotlin foreground service (the real worker).
    await NativeMonitorService.start();

    // 2. Listen to foreground-app changes so Flutter can update UI state
    //    (e.g. show "Instagram is active" badge on dashboard).
    _foregroundSub = NativeMonitorService.foregroundAppStream.listen((event) {
      _isBlockedAppActive = event['isBlocked'] as bool? ?? false;
    });

    // 3. Listen to the balance stream: if time was just earned (pushups),
    //    tell native to hide the overlay.
    TimeBankManager.balanceStream.listen((seconds) {
      if (seconds > 0) {
        // Time was earned — ensure the native overlay is dismissed.
        NativeMonitorService.hideOverlay();
      }
    });

    // 4. Keep the foreground notification text up to date.
    //    The native service deducts time; TimeBankManager.refreshBalance()
    //    (called by NativeMonitorService on each onTimeUpdated) drives this.
    _notificationTimer = Timer.periodic(interval, (_) => _updateNotification());
    await _updateNotification();

    print('[AppUsageMonitor] Started — delegating to native AppMonitorService');
    print('[AppUsageMonitor] No Accessibility Service needed!');
  }

  /// Stop monitoring.
  static Future<void> stop() async {
    _notificationTimer?.cancel();
    _notificationTimer = null;
    _foregroundSub?.cancel();
    _foregroundSub = null;
    _running = false;

    await NativeMonitorService.stop();
    print('[AppUsageMonitor] Stopped');
  }

  /// Call this whenever the blocked-apps list changes in settings.
  static Future<void> refreshBlockedApps() async {
    final apps = await BlockedAppsService.getBlockedApps();
    await NativeMonitorService.updateBlockedApps(apps);
    print('[AppUsageMonitor] Pushed ${apps.length} blocked app(s) to native service');
  }

  // ─── Private helpers ───────────────────────────────────────────────────────

  static Future<void> _updateNotification() async {
    try {
      final seconds = await TimeBankManager.getBalanceSeconds();
      final mins = seconds ~/ 60;
      final secs = seconds % 60;
      await NotificationService.updateNotification(
        minutesRemaining: mins,
        secondsRemaining: secs,
        instagramActive: _isBlockedAppActive,
      );
      await TimeBankManager.ensureDailyReset();
    } catch (e) {
      print('[AppUsageMonitor] Notification update error: $e');
    }
  }

  // Keep these for any callers that still reference them directly.
  static Future<void> showTimeUpOverlay() async {
    try {
      await _overlayChannel.invokeMethod('showOverlay');
    } catch (e) {
      print('[AppUsageMonitor] Error showing overlay via Flutter channel: $e');
    }
  }

  static Future<void> hideTimeUpOverlay() async {
    try {
      await NativeMonitorService.hideOverlay();
    } catch (e) {
      print('[AppUsageMonitor] Error hiding overlay: $e');
    }
  }

  /// No-op kept for API compatibility.
  /// The native service manages its own state — no Flutter-side flag needed.
  // ignore: avoid_print
  static void setExerciseScreenActive(bool active) {
    print('[AppUsageMonitor] setExerciseScreenActive($active) — no-op, native service handles this');
    if (!active) return; // nothing to do
    // When exercise starts, tell native to hide overlay
    NativeMonitorService.hideOverlay();
  }
}
