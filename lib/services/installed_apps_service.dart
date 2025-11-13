// InstalledAppsService - gets list of installed apps from Android using native LauncherApps
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class InstalledApp {
  final String packageName;
  final String appName;
  final ImageProvider? icon;

  InstalledApp({
    required this.packageName,
    required this.appName,
    this.icon,
  });

  factory InstalledApp.fromMap(Map<dynamic, dynamic> map) {
    ImageProvider? icon;
    final iconBase64 = map['iconBase64'] as String?;
    
    if (iconBase64 != null && iconBase64.isNotEmpty) {
      try {
        final bytes = base64Decode(iconBase64);
        icon = MemoryImage(bytes);
      } catch (e) {
        print('[InstalledApp] Error decoding icon: $e');
      }
    }
    
    return InstalledApp(
      packageName: map['packageName'] as String,
      appName: map['appName'] as String,
      icon: icon,
    );
  }
}

class InstalledAppsService {
  static const MethodChannel _channel = MethodChannel('com.fitscroll.app/accessibility');

  /// Get list of installed apps (excluding system apps and our own app)
  /// Uses native LauncherApps implementation (like DigiPaws)
  static Future<List<InstalledApp>> getInstalledApps() async {
    try {
      final List<dynamic> apps = await _channel.invokeMethod('getInstalledApps');
      return apps.map((app) => InstalledApp.fromMap(app as Map<dynamic, dynamic>)).toList();
    } catch (e) {
      print('[InstalledAppsService] Error getting installed apps: $e');
      return [];
    }
  }
}

