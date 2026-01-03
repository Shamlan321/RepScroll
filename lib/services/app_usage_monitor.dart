import 'dart:async';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'notification_service.dart';
import 'time_bank_manager.dart';
import 'blocked_apps_service.dart';

/// AppUsageMonitor - Uses Accessibility Service for real-time app detection
/// and deducts time per second when active, updating the persistent notification.
class AppUsageMonitor {
  static const MethodChannel _accessibilityChannel = MethodChannel('com.repscroll.fun/accessibility');
  static const MethodChannel _overlayChannel = MethodChannel('com.repscroll.fun/overlay');
  
  static Timer? _timer;
  static bool _running = false;
  static bool _isBlockedAppActive = false; // This now represents "any blocked app is active"
  static bool _overlayShown = false;
  static bool _isForegroundService = false;
  static bool _exerciseScreenActive = false;

  /// Set whether the exercise screen is active.
  /// When active, we might want to suppress the overlay or handle it differently.
  static void setExerciseScreenActive(bool active) {
    _exerciseScreenActive = active;
    print('[AppUsageMonitor] Exercise screen active: $active');
  }

  /// Refresh the list of blocked apps (communicates with native side if needed)
  static Future<void> refreshBlockedApps() async {
    try {
      final apps = await BlockedAppsService.getBlockedApps();
      await _accessibilityChannel.invokeMethod('updateBlockedApps', apps);
      print('[AppUsageMonitor] Updated native blocked apps list: $apps');
    } catch (e) {
      print('[AppUsageMonitor] Error refreshing blocked apps: $e');
    }
  }

  /// Start periodic monitoring. Safe to call multiple times.
  static Future<void> start({Duration interval = const Duration(seconds: 1)}) async {
    if (_running) return;
    _running = true;

    // Start foreground service for background monitoring
    await _startForegroundService();

    _setupAccessibilityListener();
    
    // Sync blocked apps list with native side
    await refreshBlockedApps();

    // Listen to time balance changes to hide overlay when time is earned
    TimeBankManager.balanceStream.listen((seconds) {
      if (seconds > 0 && _overlayShown) {
        _hideTimeUpOverlay();
      }
    });

    // Start timer for periodic time deduction and notification updates
    // This timer runs every second to deduct time when a blocked app is active
    await _tick(); // Initial tick
    _timer = Timer.periodic(interval, (_) => _tick());
    
    // ignore: avoid_print
    print('[AppUsageMonitor] started with Accessibility Service (interval=${interval.inSeconds}s)');
  }
  
  /// Set up listener for accessibility events
  /// This should be called whenever the app starts or restarts to ensure
  /// the method channel handler is registered even if Flutter was killed
  static void _setupAccessibilityListener() {
    // Remove any existing handler first to avoid duplicates
    _accessibilityChannel.setMethodCallHandler(null);
    
    _accessibilityChannel.setMethodCallHandler((call) async {
      if (call.method == 'onAppSwitch') {
        final data = call.arguments as Map<dynamic, dynamic>;
        final packageName = data['packageName'] as String? ?? '';
        final isBlockedApp = data['isBlocked'] as bool? ?? false; 
        
        print('[AppUsageMonitor] Accessibility event: package=$packageName, isBlocked=$isBlockedApp');
        
        // Update state immediately based on accessibility event
        _isBlockedAppActive = isBlockedApp;
        
        // If blocked app just opened and time is 0, show overlay immediately
        if (isBlockedApp) {
          final seconds = await TimeBankManager.getBalanceSeconds();
          if (seconds <= 0 && !_overlayShown && !_exerciseScreenActive) {
            print('[AppUsageMonitor] Blocked app opened with 0 time! Showing overlay immediately.');
            await _showTimeUpOverlay();
          }
        } else {
          // Blocked app closed or another app opened - hide overlay
          if (_overlayShown) {
            await _hideTimeUpOverlay();
          }
        }
      } else if (call.method == 'onTimeUpdate') {
        final int seconds = call.arguments as int;
        
        // Sync with TimeBankManager
        await TimeBankManager.updateBalanceFromNative(seconds);
        
        // Notify listeners to update UI
        if (_running) {
           Future.microtask(() {
             // Update notification
             final minutesRemaining = seconds ~/ 60;
             final secondsRemaining = seconds % 60;
             
             NotificationService.updateNotification(
                minutesRemaining: minutesRemaining,
                secondsRemaining: secondsRemaining,
                instagramActive: _isBlockedAppActive,
             );
           });
        }
      }
    });
    
    print('[AppUsageMonitor] Accessibility listener set up - ready to receive events');
  }

  /// Stop monitoring if running.
  static Future<void> stop() async {
    _timer?.cancel();
    _timer = null;
    _running = false;
    
    // Stop foreground service
    await _stopForegroundService();
    
    // ignore: avoid_print
    print('[AppUsageMonitor] stopped');
  }

  /// Start foreground service for background monitoring
  static Future<void> _startForegroundService() async {
    if (_isForegroundService) return;
    
    try {
      // Use the static methods from FlutterForegroundTask
      await FlutterForegroundTask.startService(
        notificationTitle: 'RepScroll Monitoring',
        notificationText: 'Tracking app usage in background',
        callback: null, // Not needed - accessibility service handles detection
      );
      
      _isForegroundService = true;
      print('[AppUsageMonitor] Foreground service started');
    } catch (e) {
      print('[AppUsageMonitor] Failed to start foreground service: $e');
    }
  }

  /// Stop foreground service
  static Future<void> _stopForegroundService() async {
    if (!_isForegroundService) return;
    
    try {
      await FlutterForegroundTask.stopService();
      _isForegroundService = false;
      print('[AppUsageMonitor] Foreground service stopped');
    } catch (e) {
      print('[AppUsageMonitor] Failed to stop foreground service: $e');
    }
  }

  static bool get isRunning => _running;

  /// Periodic tick for time deduction and notification updates
  /// Uses _isBlockedAppActive state from accessibility events (no polling needed)
  static Future<void> _tick() async {
    try {
      // 1. Sync time balance from shared prefs (native is source of truth)
      int seconds = await TimeBankManager.getBalanceSeconds();

      // 2. Poll native side to ensure we didn't miss an event
      try {
        final bool? nativeBlocked = await _accessibilityChannel.invokeMethod<bool>('isBlockedAppActive');
        if (nativeBlocked != null) {
          _isBlockedAppActive = nativeBlocked;
        }
      } catch (e) {
        print('[AppUsageMonitor] Error polling blocked status: $e');
      }

      final blockedAppActive = _isBlockedAppActive;

      // 3. Update Notification
      final minutesRemaining = seconds ~/ 60;
      final secondsRemaining = seconds % 60;

      await NotificationService.updateNotification(
        minutesRemaining: minutesRemaining,
        secondsRemaining: secondsRemaining,
        instagramActive: blockedAppActive,
      );
      
      // 4. Check for daily reset periodically
      await TimeBankManager.ensureDailyReset();
      
      print('[AppUsageMonitor] tick: active=$blockedAppActive, seconds=$seconds');
      
    } catch (e) {
      print('[AppUsageMonitor] tick error: $e');
    }
  }

  /// Show time's up overlay
  static Future<void> _showTimeUpOverlay() async {
    try {
      final bool? result = await _overlayChannel.invokeMethod('showOverlay');
      if (result == true) {
        print('[AppUsageMonitor] Native overlay shown successfully');
        _overlayShown = true;
      } else {
        print('[AppUsageMonitor] Overlay permission not granted or service failed to start');
        _overlayShown = false;
      }
    } catch (e, stackTrace) {
      print('[AppUsageMonitor] Error showing time up overlay: $e');
      print('[AppUsageMonitor] Stack trace: $stackTrace');
      _overlayShown = false;
    }
  }

  /// Hide time's up overlay
  static Future<void> _hideTimeUpOverlay() async {
    try {
      await _overlayChannel.invokeMethod('hideOverlay');
      _overlayShown = false;
      print('[AppUsageMonitor] Native overlay hidden successfully');
    } catch (e) {
      print('[AppUsageMonitor] Error hiding time up overlay: $e');
    }
  }

  /// Close blocked app if possible
  static Future<void> _closeBlockedApp() async {
    try {
      // Note: On Android, we can't directly close other apps without special permissions
      // But we can try to bring our app to the foreground and show the overlay
      print('[AppUsageMonitor] Attempting to close blocked app...');
      
      // This will show our overlay on top of the blocked app
      await _showTimeUpOverlay();
      
      // Additional attempt to minimize blocked app by showing recent apps
      // This is a workaround since we can't directly close other apps
      if (Platform.isAndroid) {
        // The overlay should block interaction effectively
        print('[AppUsageMonitor] Overlay should now block access');
      }
    } catch (e) {
      print('[AppUsageMonitor] Error closing blocked app: $e');
    }
  }
}
