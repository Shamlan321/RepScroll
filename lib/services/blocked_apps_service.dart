// BlockedAppsService - manages the list of apps that should be blocked
import 'package:shared_preferences/shared_preferences.dart';

class BlockedAppsService {
  static const String _keyBlockedApps = 'blocked_apps_list';
  static const String _defaultInstagramPackage = 'com.instagram.android';

  /// Get list of blocked app package names
  static Future<List<String>> getBlockedApps() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String>? apps = prefs.getStringList(_keyBlockedApps);

    // Return empty list - no default apps should be blocked
    if (apps == null) {
      return [];
    }

    return apps;
  }

  /// Set list of blocked app package names
  static Future<void> setBlockedApps(List<String> packageNames) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_keyBlockedApps, packageNames);
    print('[BlockedAppsService] Updated blocked apps: $packageNames');
  }

  /// Add an app to the blocked list
  static Future<void> addBlockedApp(String packageName) async {
    final apps = await getBlockedApps();
    if (!apps.contains(packageName)) {
      apps.add(packageName);
      await setBlockedApps(apps);
    }
  }

  /// Remove an app from the blocked list
  static Future<void> removeBlockedApp(String packageName) async {
    final apps = await getBlockedApps();
    apps.remove(packageName);
    // Ensure at least one app is blocked (default to Instagram if empty)
    if (apps.isEmpty) {
      apps.add(_defaultInstagramPackage);
    }
    await setBlockedApps(apps);
  }

  /// Check if an app is blocked
  static Future<bool> isAppBlocked(String packageName) async {
    final apps = await getBlockedApps();
    return apps.contains(packageName);
  }

  /// Get default Instagram package (for backward compatibility)
  static String get defaultInstagramPackage => _defaultInstagramPackage;

  /// Alias for setBlockedApps
  static Future<void> saveBlockedApps(List<String> packageNames) => setBlockedApps(packageNames);
}
