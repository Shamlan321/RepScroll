import 'dart:async';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'notification_service.dart';
import 'time_bank_manager.dart';

/// InstagramMonitor - Uses Accessibility Service for real-time Instagram detection
/// and deducts time per second when active, updating the persistent notification.
///
/// Based on DigiPaws implementation pattern:
/// - Uses AccessibilityService for event-driven app detection (no polling needed)
/// - More reliable than UsageStats polling
/// - Works even when app is backgrounded
/// - Immediate detection of app switches
class InstagramMonitor {

  static Timer? _timer;
  static bool _running = false;
  static bool _isForegroundService = false;
  static bool _isInstagramActive = false; // Current state from accessibility events
  static bool _overlayShown = false;
  
  // Method channels
  static const MethodChannel _overlayChannel = MethodChannel('com.fitscroll.app/overlay');
  static const MethodChannel _accessibilityChannel = MethodChannel('com.fitscroll.app/accessibility');

  /// Start monitoring using Accessibility Service. Safe to call multiple times.
  static Future<void> start({Duration interval = const Duration(seconds: 1)}) async {
    if (_running) return;
    _running = true;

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
    // This timer runs every second to deduct time when Instagram is active
    await _tick(); // Initial tick
    _timer = Timer.periodic(interval, (_) => _tick());
    
    // ignore: avoid_print
    print('[InstagramMonitor] started with Accessibility Service (interval=${interval.inSeconds}s)');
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
        final isInstagram = data['isInstagram'] as bool? ?? false;
        
        print('[InstagramMonitor] Accessibility event: package=$packageName, isInstagram=$isInstagram');
        
        // Update state immediately based on accessibility event
        _isInstagramActive = isInstagram;
        
        // If Instagram just opened and time is 0, show overlay immediately
        if (isInstagram) {
          final seconds = await TimeBankManager.getBalanceSeconds();
          if (seconds <= 0 && !_overlayShown) {
            print('[InstagramMonitor] Instagram opened with 0 time! Showing overlay immediately.');
            await _showTimeUpOverlay();
          }
        } else {
          // Instagram closed or another app opened - hide overlay
          if (_overlayShown) {
            await _hideTimeUpOverlay();
          }
        }
      }
    });
    
    print('[InstagramMonitor] Accessibility listener set up - ready to receive events');
  }

  /// Stop monitoring if running.
  static Future<void> stop() async {
    _timer?.cancel();
    _timer = null;
    _running = false;
    
    // Stop foreground service
    await _stopForegroundService();
    
    // ignore: avoid_print
    print('[InstagramMonitor] stopped');
  }

  /// Start foreground service for background monitoring
  static Future<void> _startForegroundService() async {
    if (_isForegroundService) return;
    
    try {
      // Use the static methods from FlutterForegroundTask
      await FlutterForegroundTask.startService(
        notificationTitle: 'RepScroll Monitoring',
        notificationText: 'Tracking Instagram usage in background',
        callback: null, // Not needed - accessibility service handles detection
      );
      
      _isForegroundService = true;
      print('[InstagramMonitor] Foreground service started');
    } catch (e) {
      print('[InstagramMonitor] Failed to start foreground service: $e');
    }
  }

  /// Stop foreground service
  static Future<void> _stopForegroundService() async {
    if (!_isForegroundService) return;
    
    try {
      await FlutterForegroundTask.stopService();
      _isForegroundService = false;
      print('[InstagramMonitor] Foreground service stopped');
    } catch (e) {
      print('[InstagramMonitor] Failed to stop foreground service: $e');
    }
  }

  // Foreground service callback removed - not needed with accessibility service
  // The accessibility service handles detection, foreground service just keeps app alive


  static bool get isRunning => _running;

  /// Periodic tick for time deduction and notification updates
  /// Uses _isInstagramActive state from accessibility events (no polling needed)
  static Future<void> _tick() async {
    try {
      int seconds = await TimeBankManager.getBalanceSeconds();
      final int prevSeconds = seconds;

      // Use accessibility service state (event-driven, no polling)
      final instagramActive = _isInstagramActive;

      if (instagramActive) {
        // Check if time is already 0 before attempting deduction
        if (seconds <= 0) {
          print('[InstagramMonitor] Instagram active with 0 time! Showing overlay.');
          // Show overlay if not already shown
          if (!_overlayShown) {
            await _showTimeUpOverlay();
          }
        } else {
          // Deduct one second if available
          final deducted = await TimeBankManager.deductSecond();
          if (!deducted) {
            print('[InstagramMonitor] Time ran out! Showing overlay (no notification).');
            // Only show overlay, no notification to avoid vibration
            await _showTimeUpOverlay();
            await _closeInstagram();
          }
        }
        seconds = await TimeBankManager.getBalanceSeconds();
      } else {
        // If Instagram is not active, hide overlay (regardless of time balance)
        // This ensures overlay disappears when user switches apps or goes to home
        if (_overlayShown) {
          await _hideTimeUpOverlay();
        }
      }

      print('[InstagramMonitor] tick: active=$instagramActive, seconds=$seconds (prev=$prevSeconds)');

      final minutesRemaining = seconds ~/ 60;
      final secondsRemaining = seconds % 60;

      await NotificationService.updateNotification(
        minutesRemaining: minutesRemaining,
        secondsRemaining: secondsRemaining,
        instagramActive: instagramActive,
      );
    } catch (e) {
      print('[InstagramMonitor] tick error: $e');
    }
  }

  // All UsageStats-based detection code removed - now using Accessibility Service
  // The accessibility service provides real-time event-driven detection
  // which is more reliable and doesn't require polling or complex event analysis




  static Future<void> startMonitoring() async {
    // Delegate to existing start() which handles monitoring and notifications
    await start();
  }

  /// Show time's up overlay
  static Future<void> _showTimeUpOverlay() async {
    if (_overlayShown) {
      print('[InstagramMonitor] Overlay already shown, skipping');
      return; // Prevent multiple overlays
    }

    try {
      print('[InstagramMonitor] Attempting to show overlay via method channel...');
      final result = await _overlayChannel.invokeMethod('showOverlay');
      print('[InstagramMonitor] Method channel result: $result');
      if (result == true) {
        print('[InstagramMonitor] Native overlay shown successfully');
        _overlayShown = true;
      } else {
        print('[InstagramMonitor] Overlay permission not granted or service failed to start');
        _overlayShown = false;
      }
    } catch (e, stackTrace) {
      print('[InstagramMonitor] Error showing time up overlay: $e');
      print('[InstagramMonitor] Stack trace: $stackTrace');
      _overlayShown = false;
    }
  }

  /// Hide time's up overlay
  static Future<void> _hideTimeUpOverlay() async {
    try {
      await _overlayChannel.invokeMethod('hideOverlay');
      _overlayShown = false;
      print('[InstagramMonitor] Native overlay hidden successfully');
    } catch (e) {
      print('[InstagramMonitor] Error hiding time up overlay: $e');
    }
  }

  /// Close Instagram app if possible
  static Future<void> _closeInstagram() async {
    try {
      // Note: On Android, we can't directly close other apps without special permissions
      // But we can try to bring our app to the foreground and show the overlay
      print('[InstagramMonitor] Attempting to close Instagram...');
      
      // This will show our overlay on top of Instagram
      await _showTimeUpOverlay();
      
      // Additional attempt to minimize Instagram by showing recent apps
      // This is a workaround since we can't directly close other apps
      if (Platform.isAndroid) {
        // The overlay should block Instagram interaction effectively
        print('[InstagramMonitor] Overlay should now block Instagram access');
      }
    } catch (e) {
      print('[InstagramMonitor] Error closing Instagram: $e');
    }
  }
}