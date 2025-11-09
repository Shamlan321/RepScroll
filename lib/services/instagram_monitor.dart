import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'package:flutter/services.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:usage_stats/usage_stats.dart';
import 'notification_service.dart';
import 'time_bank_manager.dart';

/// InstagramMonitor - polls UsageStats to detect if Instagram is foreground,
/// deducts time per second when active, and updates the persistent notification.
///
/// This is an MVP skeleton. Overlay-block behavior when time runs out
class InstagramMonitor {

  static Timer? _monitorTimer;
  static bool _isInstagramInForeground = false;
  static const String _instagramPkg = 'com.instagram.android';
  static const String _selfPkg = 'com.fitscroll.app';
  static Timer? _timer;
  static bool _running = false;
  static bool _isForegroundService = false;
  static bool _lastActiveInstagram = false;
  static bool _overlayShown = false;
  
  // Method channel for native overlay
  static const MethodChannel _overlayChannel = MethodChannel('com.fitscroll.app/overlay');

  /// Start periodic monitoring. Safe to call multiple times.
  static Future<void> start({Duration interval = const Duration(seconds: 1)}) async {
    if (_running) return;
    _running = true;

    // Start foreground service for background monitoring
    await _startForegroundService();

    // Listen to time balance changes to hide overlay when time is earned
    TimeBankManager.balanceStream.listen((seconds) {
      if (seconds > 0 && _overlayShown) {
        _hideTimeUpOverlay();
      }
    });

    // Immediate tick to populate notification quickly
    await _tick();

    _timer = Timer.periodic(interval, (_) => _tick());
    // ignore: avoid_print
    print('[InstagramMonitor] started with interval=${interval.inSeconds}s');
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
        notificationTitle: 'FitScroll Monitoring',
        notificationText: 'Tracking Instagram usage in background',
        callback: _onStartForegroundTask,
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

  /// Foreground service callback when started
  static void _onStartForegroundTask(DateTime timestamp, SendPort? sendPort) {
    print('[InstagramMonitor] Foreground service callback started');
    // This runs in a separate isolate, so we need to reinitialize monitoring
    if (sendPort != null) {
      // Send periodic updates to main isolate
      Timer.periodic(const Duration(seconds: 1), (timer) {
        sendPort.send({'type': 'poll', 'timestamp': DateTime.now().toIso8601String()});
      });
    }
  }

  /// Handle data received from foreground service
  static void _onReceiveForegroundTaskData(Object data) {
    if (data is Map<String, dynamic>) {
      if (data['type'] == 'poll') {
        // Trigger a poll from the main isolate
        _tick();
      }
    }
  }

  /// Handle foreground service stop
  static void _onStopForegroundTask(DateTime timestamp) {
    print('[InstagramMonitor] Foreground service stopped');
    _isForegroundService = false;
  }

  static bool get isRunning => _running;

  static Future<void> _tick() async {
    try {
      final hasPermission = await _hasUsageAccess();
      bool instagramActive = false;

      if (hasPermission) {
        instagramActive = await _isInstagramForeground();
        if (!instagramActive) {
          // Light diagnostics to help understand detection on device
          await _debugLogRecentEvents();
        }
      }

      int seconds = await TimeBankManager.getBalanceSeconds();
      final int prevSeconds = seconds;

      if (instagramActive) {
        // Deduct one second if available
        final deducted = await TimeBankManager.deductSecond();
        if (!deducted) {
          print('[InstagramMonitor] Time ran out! Showing overlay and critical notification.');
          await NotificationService.showTimeUpNotification();
          await _showTimeUpOverlay();
          await _closeInstagram();
        }
        seconds = await TimeBankManager.getBalanceSeconds();
      } else {
        // If Instagram is not active, hide overlay (regardless of time balance)
        // This ensures overlay disappears when user switches apps or goes to home
        if (_overlayShown) {
          await _hideTimeUpOverlay();
        }
      }

      print('[InstagramMonitor] tick: active=' + instagramActive.toString() + ', seconds=' + seconds.toString() + ' (prev=' + prevSeconds.toString() + ')');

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

  /// Checks if the app has usage access.
  static Future<bool> _hasUsageAccess() async {
    try {
      final granted = await UsageStats.checkUsagePermission();
      return granted == true;
    } catch (_) {
      return false;
    }
  }

  /// Best-effort check whether Instagram is currently in foreground by
  /// querying recent usage events and looking for a foreground event.
  static Future<bool> _isInstagramForeground() async {
    try {
      final end = DateTime.now();
      // Longer window for transition events
      final start = end.subtract(const Duration(minutes: 5));
      final events = await UsageStats.queryEvents(start, end);

      if (events != null && events.isNotEmpty) {
        for (final ev in events.reversed) {
          final pkg = ev.packageName ?? '';
          final type = ev.eventType;
          // Ignore our own app/service events
          if (pkg == _selfPkg) continue;
          if (_isForegroundEventType(type)) {
            final isInstagram = pkg == _instagramPkg;
            _lastActiveInstagram = isInstagram;
            return isInstagram;
          }
          if (pkg == _instagramPkg && _isBackgroundEventType(type)) {
            _lastActiveInstagram = false;
            return false;
          }
        }
      }

      // Fallback: infer by lastTimeUsed in recent usage stats
      final fg = await _getCurrentForegroundApp();
      if (fg != null) {
        final isInstagram = fg == _instagramPkg;
        print('[InstagramMonitor] fallback foreground pkg=$fg');
        _lastActiveInstagram = isInstagram;
        return isInstagram;
      }

      // No decisive info; keep last known state
      return _lastActiveInstagram;
    } catch (_) {
      return _lastActiveInstagram;
    }
  }

  /// Accept both string/int encodings from plugin for event types.
  static bool _isForegroundEventType(dynamic t) {
    // MOVE_TO_FOREGROUND = 1, ACTIVITY_RESUMED = 7
    if (t is int) {
      return t == 1 || t == 7;
    }
    if (t is String) {
      final s = t.toUpperCase();
      return s == 'MOVE_TO_FOREGROUND' || s == 'ACTIVITY_RESUMED';
    }
    return false;
  }

  static bool _isBackgroundEventType(dynamic t) {
    // MOVE_TO_BACKGROUND = 2, ACTIVITY_PAUSED = 6
    if (t is int) {
      return t == 2 || t == 6;
    }
    if (t is String) {
      final s = t.toUpperCase();
      return s == 'MOVE_TO_BACKGROUND' || s == 'ACTIVITY_PAUSED';
    }
    return false;
  }
  
  static Future<String?> _getCurrentForegroundApp() async {
    try {
      final end = DateTime.now();
      final start = end.subtract(const Duration(seconds: 30));
      final stats = await UsageStats.queryUsageStats(start, end);
      if (stats == null || stats.isEmpty) {
        print('[InstagramMonitor] usage stats: empty');
        return null;
      }
      // Prefer packages with recent lastTimeUsed and non-trivial foreground time in window
      stats.sort((a, b) {
        final aLast = int.tryParse(a.lastTimeUsed ?? '0') ?? 0;
        final bLast = int.tryParse(b.lastTimeUsed ?? '0') ?? 0;
        if (bLast != aLast) return bLast.compareTo(aLast);
        final aFg = int.tryParse(a.totalTimeInForeground ?? '0') ?? 0;
        final bFg = int.tryParse(b.totalTimeInForeground ?? '0') ?? 0;
        return bFg.compareTo(aFg);
      });
      // Log top few to aid diagnosis
      for (int i = 0; i < (stats.length < 3 ? stats.length : 3); i++) {
        final s = stats[i];
        print('[InstagramMonitor] usage top${i + 1}: pkg=${s.packageName}, last=${s.lastTimeUsed}, fg=${s.totalTimeInForeground}');
      }
      // Choose first that isn't our own app and has >1s foreground time
      for (final s in stats) {
        final pkg = s.packageName ?? '';
        if (pkg.isEmpty || pkg == _selfPkg) continue;
        final fgMs = int.tryParse(s.totalTimeInForeground ?? '0') ?? 0;
        if (fgMs >= 1000) {
          return pkg;
        }
      }
      return stats.first.packageName;
    } catch (e) {
      print('[InstagramMonitor] usage stats fallback error: $e');
      return null;
    }
  }
  
  static Future<void> _debugLogRecentEvents() async {
    try {
      final end = DateTime.now();
      final start = end.subtract(const Duration(seconds: 30));
      final events = await UsageStats.queryEvents(start, end);
      if (events == null || events.isEmpty) {
        print('[InstagramMonitor] recent events: none');
        return;
      }
      final latest = events.length > 10 ? events.sublist(events.length - 10) : events;
      for (final ev in latest) {
        print('[InstagramMonitor] event pkg=${ev.packageName}, type=${ev.eventType}');
      }
    } catch (e) {
      print('[InstagramMonitor] recent events log error: $e');
    }
  }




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