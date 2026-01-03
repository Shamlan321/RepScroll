// InstalledAppsService - gets list of installed apps from Android using native LauncherApps
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart'; // for compute

class InstalledApp {
  final String packageName;
  final String appName;
  final Uint8List? iconBytes;

  InstalledApp({
    required this.packageName,
    required this.appName,
    this.iconBytes,
  });
  
  // Helper to get ImageProvider for UI
  ImageProvider? get icon => iconBytes != null ? MemoryImage(iconBytes!) : null;

  factory InstalledApp.fromMap(Map<dynamic, dynamic> map) {
    Uint8List? bytes;
    final iconBase64 = map['iconBase64'] as String?;
    
    if (iconBase64 != null && iconBase64.isNotEmpty) {
      try {
        bytes = base64Decode(iconBase64);
      } catch (e) {
        debugPrint('[InstalledApp] Error decoding icon: $e');
      }
    }
    
    return InstalledApp(
      packageName: map['packageName'] as String,
      appName: map['appName'] as String,
      iconBytes: bytes,
    );
  }
}

class InstalledAppsService {
  static const MethodChannel _channel = MethodChannel('com.repscroll.fun/accessibility');
  
  // Cache to store apps after first load
  static List<InstalledApp>? _cache;
  // Cache to store loaded icons (packageName -> bytes)
  static final Map<String, Uint8List> _iconCache = {};

  /// Get list of installed apps (excluding system apps and our own app)
  /// Uses native LauncherApps implementation (like DigiPaws)
  static Future<List<InstalledApp>> getInstalledApps({bool forceRefresh = false}) async {
    // Return cache if available
    if (_cache != null && !forceRefresh) {
      return _cache!;
    }

    try {
      // 1. Fetch raw data asynchronously (no freeze)
      // Optimized: includeIcons: false prevents massive Base64 Transfer
      final List<dynamic> rawApps = await _channel.invokeMethod('getInstalledApps', {
        'includeIcons': false
      });
      
      // 2. Parse in background isolate
      final parsedApps = await compute(_parseApps, rawApps);
      
      _cache = parsedApps;
      return parsedApps;
    } catch (e) {
      debugPrint('[InstalledAppsService] Error getting installed apps: $e');
      return [];
    }
  }

  // Fetch icon for a single app (Lazy Loading)
  static Future<Uint8List?> getAppIcon(String packageName) async {
    // Check cache first
    if (_iconCache.containsKey(packageName)) {
      return _iconCache[packageName];
    }

    try {
      final String? base64Icon = await _channel.invokeMethod('getAppIcon', {
        'packageName': packageName
      });
      if (base64Icon != null && base64Icon.isNotEmpty) {
        final bytes = base64Decode(base64Icon);
        _iconCache[packageName] = bytes; // Store in cache
        return bytes;
      }
    } catch (e) {
      debugPrint('[InstalledAppsService] Error fetching icon for $packageName: $e');
    }
    return null;
  }

  // Top-level function for compute
  static List<InstalledApp> _parseApps(List<dynamic> rawApps) {
    return rawApps.map((app) => InstalledApp.fromMap(app as Map<dynamic, dynamic>)).toList();
  }
}
