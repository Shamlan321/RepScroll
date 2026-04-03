// DEPRECATED — AppUsageTracker
//
// This file is kept for reference only. The Dart-based UsageStats polling
// approach documented here did NOT work because:
//
//   1. The event type was wrong: '11' should have been '1' (ACTIVITY_RESUMED)
//   2. Flutter isolate is suspended when the user is inside another app,
//      so the Timer.periodic poll never fires when it matters most.
//   3. Android 10+ requires polling from a native ForegroundService context.
//
// The working replacement is:
//   • Kotlin:  AppMonitorService.kt  (native foreground service)
//   • Dart:    NativeMonitorService  (Dart bridge / MethodChannel wrapper)
//
// DO NOT USE — retained for forensic reference only.

import 'dart:async';

// ignore_for_file: unused_import
import 'time_bank_manager.dart';
import 'notification_service.dart';
import 'blocked_apps_service.dart';

@Deprecated('Use NativeMonitorService instead. See AppMonitorService.kt.')
class AppUsageTracker {
  static bool get isBlockedAppActive => false;

  @Deprecated('Use NativeMonitorService.start()')
  static Future<void> start() async {
    print(
      '[AppUsageTracker] DEPRECATED — use NativeMonitorService instead. '
      'This class is a no-op.',
    );
  }

  @Deprecated('Use NativeMonitorService.stop()')
  static Future<void> stop() async {
    print('[AppUsageTracker] DEPRECATED stop() — no-op');
  }
}
