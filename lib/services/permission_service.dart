// PermissionService - handles runtime and special permissions required by RepScroll
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';
import 'native_monitor_service.dart';

class PermissionService {
  // Request CAMERA runtime permission
  static Future<bool> requestCamera() async {
    final status = await Permission.camera.request();
    return status.isGranted;
  }

  // Request POST_NOTIFICATIONS (Android 13+); no-op on lower APIs
  static Future<bool> requestNotification() async {
    final status = await Permission.notification.request();
    return status.isGranted || status.isLimited;
  }

  // Check Usage Access (special permission)
  // Uses the native AppMonitorService check which actually queries data
  // availability — more reliable than checking the flag alone.
  static Future<bool> isUsageAccessGranted() async {
    try {
      return await NativeMonitorService.checkUsagePermission();
    } catch (_) {
      return false;
    }
  }

  // Open Usage Access settings page
  static Future<void> openUsageAccessSettings() async {
    try {
      // Direct the user to the Usage Access settings
      const channel = MethodChannel('com.repscroll.fun/overlay');
      await channel.invokeMethod('openUsageAccessSettings');
    } catch (_) {
      // Fallback: open general app settings
      await openAppSettings();
    }
  }

  // Check "Display over other apps" permission
  static Future<bool> isOverlayGranted() async {
    try {
      return await FlutterOverlayWindow.isPermissionGranted();
    } catch (_) {
      return false;
    }
  }

  // Request overlay permission
  static Future<bool> requestOverlay() async {
    try {
      final granted = await FlutterOverlayWindow.isPermissionGranted();
      if (granted) return true;
      await FlutterOverlayWindow.requestPermission();
      return await FlutterOverlayWindow.isPermissionGranted();
    } catch (_) {
      return false;
    }
  }

  // Battery optimization exemption: open settings as a fallback
  static Future<void> openBatteryOptimizationSettings() async {
    // No direct API in permission_handler; open app settings as fallback
    await openAppSettings();
  }

  // Check core runtime permissions (without requesting)
  static Future<bool> areCoreRuntimePermissionsGranted() async {
    final cam = await Permission.camera.status;
    final noti = await Permission.notification.status;
    return cam.isGranted && (noti.isGranted || noti.isLimited);
  }

  // Request core runtime permissions (camera + notifications)
  static Future<bool> requestCoreRuntimePermissions() async {
    final results = await [
      Permission.camera,
      Permission.notification,
    ].request();
    final camOk = results[Permission.camera]?.isGranted ?? false;
    final notiStatus = results[Permission.notification];
    final notiOk = (notiStatus?.isGranted ?? false) || (notiStatus?.isLimited ?? false);
    return camOk && notiOk;
  }

  // Ensure all required permissions. Returns true if everything is granted.
  static Future<bool> ensureAllRequired() async {
    // Request core runtime permissions first
    final coreOk = await requestCoreRuntimePermissions();

    // Usage access
    var usageOk = await isUsageAccessGranted();
    if (!usageOk) {
      await openUsageAccessSettings();
      usageOk = await isUsageAccessGranted();
    }

    // Overlay
    var overlayOk = await isOverlayGranted();
    if (!overlayOk) {
      overlayOk = await requestOverlay();
    }

    return coreOk && usageOk && overlayOk;
  }

  // DEPRECATED: Accessibility Service no longer needed!
  // Using UsageStats polling instead
  static Future<bool> isAccessibilityGranted() async {
    print('[PermissionService] WARNING: isAccessibilityGranted is deprecated - accessibility service no longer needed!');
    return false; // Always return false since we don't use it anymore
  }
  
  static Future<void> openAccessibilitySettings() async {
    print('[PermissionService] WARNING: openAccessibilitySettings is deprecated - accessibility service no longer needed!');
    // Do nothing - we don't need accessibility service anymore
  }
  
  static Future<void> requestAccessibilityPermission() async {
    print('[PermissionService] WARNING: requestAccessibilityPermission is deprecated - accessibility service no longer needed!');
    // Do nothing
  }

  // Retrieve a snapshot of all statuses (NO LONGER NEEDS ACCESSIBILITY)
  static Future<Map<String, bool>> statusSummary() async {
    final cam = await Permission.camera.status;
    final noti = await Permission.notification.status;
    final usage = await isUsageAccessGranted();
    final overlay = await isOverlayGranted();
    return {
      'camera': cam.isGranted,
      'notification': noti.isGranted || noti.isLimited,
      'usage_access': usage,
      'overlay': overlay,
      // Removed: 'accessibility' - no longer needed!
    };
  }
  // Aliases for backward compatibility
  static Future<bool> isCameraPermissionGranted() async {
    final status = await Permission.camera.status;
    return status.isGranted;
  }

  static Future<bool> isOverlayPermissionGranted() => isOverlayGranted();
  
  static Future<bool> isUsagePermissionGranted() => isUsageAccessGranted();
  
  static Future<bool> isNotificationPermissionGranted() async {
    final status = await Permission.notification.status;
    return status.isGranted || status.isLimited;
  }

  static Future<bool> requestCameraPermission() => requestCamera();
  
  static Future<bool> requestOverlayPermission() => requestOverlay();
  
  static Future<void> requestUsagePermission() => openUsageAccessSettings();
  
  static Future<bool> requestNotificationPermission() => requestNotification();
}