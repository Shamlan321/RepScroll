import 'dart:async';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'notification_service.dart';
import 'time_bank_manager.dart';
import 'blocked_apps_service.dart';

/// AppUsageMonitor - Uses Accessibility Service for real-time blocked app detection
/// and deducts time per second when any blocked app is active, updating the persistent notification.
///
/// Based on DigiPaws implementation pattern:
/// - Uses AccessibilityService for event-driven app detection (no polling needed)
/// - More reliable than UsageStats polling
/// - Works even when app is backgrounded
/// - Immediate detection of app switches
/// - Supports multiple blocked apps with shared time bank
class AppUsageMonitor {
  static Timer? _timer;
  static bool _running = false;
  static bool _isForegroundService = false;
  static String? _currentBlockedApp; // Package name of currently active blocked app
  static bool _isBlockedAppActive = false; // Whether any blocked app is currently active
  static bool _overlayShown = false;
  static bool _exerciseScreenActive = false; // Whether exercise screen is currently active
  
  // Method channels
  static const MethodChannel _overlayChannel = MethodChannel('com.fitscroll.app/overlay');
  static const MethodChannel _accessibilityChannel = MethodChannel('com.fitscroll.app/accessibility');

  /// Start monitoring using Accessibility Service. Safe to call multiple times.
  static Future<void> start({Duration interval = const Duration(seconds: 1)}) async {
    if (_running) return;
    _running = true;

    // Load blocked apps and update native service
    await _updateBlockedAppsInNative();

    // Start foreground service for background operation
    await _startForegroundService();

    // Set up accessibility event listener
    _setupAccessibilityListener();

    // Listen to time balance changes to hide overlay when time is earned
    TimeBankManager.balanceStream.listen((seconds) {
      if (seconds > 0 && _overlayShown) {
        _hideTimeUpOverlay();
      }
    });

    // Start timer for periodic time deduction and notification updates
    await _tick(); // Initial tick
    _timer = Timer.periodic(interval, (_) => _tick());
    
    print('[AppUsageMonitor] started with Accessibility Service (interval=${interval.inSeconds}s)');
  }

  /// Update blocked apps list in native accessibility service
  static Future<void> _updateBlockedAppsInNative() async {
    try {
      final blockedApps = await BlockedAppsService.getBlockedApps();
      await _accessibilityChannel.invokeMethod('updateBlockedApps', blockedApps);
      print('[AppUsageMonitor] Updated native service with blocked apps: $blockedApps');
    } catch (e) {
      print('[AppUsageMonitor] Error updating blocked apps in native: $e');
    }
  }

  /// Refresh blocked apps list (call when user changes settings)
  static Future<void> refreshBlockedApps() async {
    await _updateBlockedAppsInNative();
  }
  
  /// Set up listener for accessibility events
  static void _setupAccessibilityListener() {
    _accessibilityChannel.setMethodCallHandler(null);
    
    _accessibilityChannel.setMethodCallHandler((call) async {
      if (call.method == 'onAppSwitch') {
        final data = call.arguments as Map<dynamic, dynamic>;
        final packageName = data['packageName'] as String? ?? '';
        final isBlocked = data['isBlocked'] as bool? ?? false;
        
        print('[AppUsageMonitor] Accessibility event: package=$packageName, isBlocked=$isBlocked');
        
        // Update state immediately based on accessibility event
        _isBlockedAppActive = isBlocked;
        _currentBlockedApp = isBlocked ? packageName : null;
        
        // If a blocked app just opened and time is 0, show overlay immediately
        if (isBlocked) {
          final seconds = await TimeBankManager.getBalanceSeconds();
          if (seconds <= 0 && !_overlayShown) {
            print('[AppUsageMonitor] Blocked app ($packageName) opened with 0 time! Showing overlay immediately.');
            await _showTimeUpOverlay(packageName);
          }
        } else {
          // Blocked app closed or another app opened - hide overlay
          if (_overlayShown) {
            await _hideTimeUpOverlay();
          }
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
    
    await _stopForegroundService();
    
    print('[AppUsageMonitor] stopped');
  }

  /// Start foreground service for background monitoring
  static Future<void> _startForegroundService() async {
    if (_isForegroundService) return;
    
    try {
      await FlutterForegroundTask.startService(
        notificationTitle: 'RepScroll Monitoring',
        notificationText: 'Tracking app usage in background',
        callback: null,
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
  static Future<void> _tick() async {
    try {
      int seconds = await TimeBankManager.getBalanceSeconds();
      final int prevSeconds = seconds;

      final blockedAppActive = _isBlockedAppActive;

      if (blockedAppActive) {
        if (seconds <= 0) {
          print('[AppUsageMonitor] Blocked app active with 0 time! Showing overlay.');
          if (!_overlayShown) {
            await _showTimeUpOverlay(_currentBlockedApp ?? 'unknown');
          }
        } else {
          final deducted = await TimeBankManager.deductSecond();
          if (!deducted) {
            print('[AppUsageMonitor] Time ran out! Showing overlay.');
            await _showTimeUpOverlay(_currentBlockedApp ?? 'unknown');
            await _closeBlockedApp();
          }
        }
        seconds = await TimeBankManager.getBalanceSeconds();
      } else {
        // Only hide overlay if exercise screen is not active
        // Exercise screen should not trigger overlay hide logic
        if (_overlayShown && !_exerciseScreenActive) {
          await _hideTimeUpOverlay();
        }
      }

      print('[AppUsageMonitor] tick: active=$blockedAppActive, app=${_currentBlockedApp ?? "none"}, seconds=$seconds (prev=$prevSeconds)');

      final minutesRemaining = seconds ~/ 60;
      final secondsRemaining = seconds % 60;

      await NotificationService.updateNotification(
        minutesRemaining: minutesRemaining,
        secondsRemaining: secondsRemaining,
        blockedAppActive: blockedAppActive,
        currentAppName: _currentBlockedApp,
      );
    } catch (e) {
      print('[AppUsageMonitor] tick error: $e');
    }
  }

  /// Show time's up overlay
  static Future<void> _showTimeUpOverlay(String packageName) async {
    if (_overlayShown) {
      print('[AppUsageMonitor] Overlay already shown, skipping');
      return;
    }

    try {
      print('[AppUsageMonitor] Attempting to show overlay for $packageName...');
      final result = await _overlayChannel.invokeMethod('showOverlay', {'packageName': packageName});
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
      print('[AppUsageMonitor] Attempting to close blocked app...');
      await _showTimeUpOverlay(_currentBlockedApp ?? 'unknown');
      if (Platform.isAndroid) {
        print('[AppUsageMonitor] Overlay should now block app access');
      }
    } catch (e) {
      print('[AppUsageMonitor] Error closing blocked app: $e');
    }
  }

  // Backward compatibility alias
  static Future<void> startMonitoring() async {
    await start();
  }

  /// Mark exercise screen as active/inactive
  static void setExerciseScreenActive(bool isActive) {
    _exerciseScreenActive = isActive;
    print('[AppUsageMonitor] Exercise screen active: $_exerciseScreenActive');
  }
}

