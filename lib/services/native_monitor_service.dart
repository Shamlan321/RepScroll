// NativeMonitorService — Dart bridge to the native AppMonitorService (Kotlin)
//
// This replaces the broken Dart-based AppUsageTracker / UsageStats.queryEvents approach.
// The actual foreground-app polling happens in the Kotlin foreground service, which:
//   • Survives when Flutter is backgrounded (user is inside Instagram)
//   • Uses the correct ACTIVITY_RESUMED event for Android 10+ / API 29+
//   • Deducts time directly in native SharedPreferences (same file Flutter reads)
//   • Shows/hides the block overlay via WindowManager TYPE_APPLICATION_OVERLAY
//
// This Dart class provides the control API and receives callbacks from native
// for Flutter UI updates (balance display, foreground-app state).

import 'dart:async';
import 'package:flutter/services.dart';
import 'blocked_apps_service.dart';
import 'time_bank_manager.dart';

class NativeMonitorService {
  static const _channel = MethodChannel('com.repscroll.fun/monitor');

  static bool _running = false;
  static StreamSubscription<int>? _balanceSub;

  // Broadcast the foreground package name so screens can react
  static final _foregroundAppController =
      StreamController<Map<String, dynamic>>.broadcast();
  static Stream<Map<String, dynamic>> get foregroundAppStream =>
      _foregroundAppController.stream;

  static bool get isRunning => _running;

  // ─── Public API ────────────────────────────────────────────────────────────

  /// Start the native foreground monitoring service.
  /// Reads the current blocked-apps list from [BlockedAppsService] and passes
  /// it to the native AppMonitorService on startup.
  static Future<void> start() async {
    if (_running) {
      print('[NativeMonitorService] Already running — skipping start');
      return;
    }

    // Register the incoming native→Flutter handler BEFORE starting the service
    // so we don't miss any early callbacks.
    _channel.setMethodCallHandler(_handleNativeCall);

    try {
      final blockedApps = await BlockedAppsService.getBlockedApps();
      await _channel.invokeMethod<bool>('startMonitor', {
        'blockedApps': blockedApps,
      });
      _running = true;
      print(
        '[NativeMonitorService] Started — '
        '${blockedApps.length} blocked app(s): $blockedApps',
      );
    } on PlatformException catch (e) {
      print('[NativeMonitorService] PlatformException starting: ${e.message}');
    } catch (e) {
      print('[NativeMonitorService] Error starting: $e');
    }
  }

  /// Stop the native monitoring service.
  static Future<void> stop() async {
    try {
      await _channel.invokeMethod('stopMonitor');
      _running = false;
      _channel.setMethodCallHandler(null);
      print('[NativeMonitorService] Stopped');
    } catch (e) {
      print('[NativeMonitorService] Error stopping: $e');
    }
  }

  /// Push an updated list of blocked package names to the running service.
  /// Call this whenever the user changes blocked-apps selection.
  static Future<void> updateBlockedApps(List<String> packageNames) async {
    try {
      await _channel.invokeMethod('updateBlockedApps', {
        'blockedApps': packageNames,
      });
      print('[NativeMonitorService] Updated blocked apps: $packageNames');
    } catch (e) {
      print('[NativeMonitorService] Error updating blocked apps: $e');
    }
  }

  /// Tell the native service to hide the block overlay.
  /// Call this after live pushup session finishes and time is earned.
  static Future<void> hideOverlay() async {
    try {
      await _channel.invokeMethod('hideOverlay');
    } catch (e) {
      print('[NativeMonitorService] Error hiding overlay: $e');
    }
  }

  /// Returns whether the native service is currently running.
  static Future<bool> checkIsRunning() async {
    try {
      final result = await _channel.invokeMethod<bool>('isMonitorRunning');
      _running = result ?? false;
      return _running;
    } catch (e) {
      return false;
    }
  }

  /// Returns whether the user has granted Usage Access permission.
  /// Uses a native query to verify actual data availability (not just the flag).
  static Future<bool> checkUsagePermission() async {
    try {
      final result = await _channel.invokeMethod<bool>('checkUsagePermission');
      return result ?? false;
    } catch (e) {
      print('[NativeMonitorService] Error checking usage permission: $e');
      return false;
    }
  }

  // ─── Native → Flutter callbacks ────────────────────────────────────────────

  static Future<dynamic> _handleNativeCall(MethodCall call) async {
    switch (call.method) {
      // ── The blocked app reporting the current foreground app ─────────────
      case 'onForegroundAppChanged':
        final args = call.arguments as Map<dynamic, dynamic>? ?? {};
        final pkg = args['packageName'] as String? ?? '';
        final isBlocked = args['isBlocked'] as bool? ?? false;
        print('[NativeMonitorService] Foreground: $pkg  blocked=$isBlocked');
        _foregroundAppController.add({
          'packageName': pkg,
          'isBlocked': isBlocked,
        });
        break;

      // ── Native deducted 1 second; sync Flutter's balance display ─────────
      case 'onTimeUpdated':
        // The native service already wrote the new value to SharedPreferences.
        // We just need Flutter to re-read from disk and broadcast to the UI.
        final seconds = call.arguments;
        if (seconds is int) {
          // Fast path: native already computed the value, skip the disk read.
          await TimeBankManager.updateBalanceFromNative(seconds);
        } else {
          // Fallback: reload from SharedPreferences directly.
          await TimeBankManager.refreshBalance();
        }
        break;

      // ── Overlay visibility events (for Flutter analytics / UI state) ──────
      case 'onOverlayShown':
        final pkg = call.arguments as String? ?? '';
        print('[NativeMonitorService] Native overlay SHOWN for $pkg');
        break;

      case 'onOverlayHidden':
        print('[NativeMonitorService] Native overlay HIDDEN');
        break;

      default:
        print('[NativeMonitorService] Unhandled native call: ${call.method}');
    }
  }

  // ─── Cleanup ───────────────────────────────────────────────────────────────

  static void dispose() {
    _balanceSub?.cancel();
    _foregroundAppController.close();
  }
}
