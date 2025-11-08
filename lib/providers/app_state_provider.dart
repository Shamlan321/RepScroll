import 'package:flutter/foundation.dart';
import '../services/instagram_monitor.dart';
import '../services/permission_service.dart';

/// AppStateProvider - central app status and permission orchestration.
/// Exposes:
/// - permissions snapshot and "all granted" convenience
/// - monitoring state with start/stop controls for InstagramMonitor
/// - initialization bootstrap that refreshes permissions
class AppStateProvider extends ChangeNotifier {
  AppStateProvider() {
    _bootstrap();
  }

  bool _initializing = true;
  bool _monitoring = false;

  Map<String, bool> _permissions = const {
    'camera': false,
    'notification': false,
    'usage_access': false,
    'overlay': false,
  };

  bool get initializing => _initializing;
  bool get monitoring => _monitoring;
  Map<String, bool> get permissions => _permissions;

  bool get allPermissionsGranted {
    return _permissions.values.every((v) => v == true);
  }

  Future<void> _bootstrap() async {
    await refreshPermissions();
    _initializing = false;
    notifyListeners();
  }

  /// Refresh the permission snapshot from PermissionService.
  Future<void> refreshPermissions() async {
    final summary = await PermissionService.statusSummary();
    _permissions = {
      'camera': summary['camera'] ?? false,
      'notification': summary['notification'] ?? false,
      'usage_access': summary['usage_access'] ?? false,
      'overlay': summary['overlay'] ?? false,
    };
    notifyListeners();
  }

  /// Attempt to ensure all required permissions by requesting/opening settings as needed.
  /// Returns true if everything is granted afterwards.
  Future<bool> ensureAllPermissions() async {
    final ok = await PermissionService.ensureAllRequired();
    await refreshPermissions();
    return ok;
  }

  /// Start the Instagram monitoring loop if not already running.
  void startMonitoring() {
    if (_monitoring) return;
    InstagramMonitor.start();
    _monitoring = true;
    notifyListeners();
  }

  /// Stop the Instagram monitoring loop if running.
  void stopMonitoring() {
    if (!_monitoring) return;
    InstagramMonitor.stop();
    _monitoring = false;
    notifyListeners();
  }
}