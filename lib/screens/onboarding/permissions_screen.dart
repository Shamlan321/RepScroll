import 'package:flutter/material.dart';
import '../../services/permission_service.dart';

class PermissionsScreen extends StatefulWidget {
  const PermissionsScreen({super.key});

  @override
  State<PermissionsScreen> createState() => _PermissionsScreenState();
}

class _PermissionsScreenState extends State<PermissionsScreen> {
  bool _cameraGranted = false;
  bool _notificationGranted = false;
  bool _usageAccessGranted = false;
  bool _overlayGranted = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _refreshStatuses();
  }

  Future<void> _refreshStatuses() async {
    setState(() {
      _loading = true;
    });
    final summary = await PermissionService.statusSummary();
    setState(() {
      _cameraGranted = summary['camera'] ?? false;
      _notificationGranted = summary['notification'] ?? false;
      _usageAccessGranted = summary['usage_access'] ?? false;
      _overlayGranted = summary['overlay'] ?? false;
      _loading = false;
    });
  }

  Future<void> _requestCoreRuntime() async {
    await PermissionService.requestCoreRuntimePermissions();
    await _refreshStatuses();
  }

  Future<void> _openUsageAccessSettings() async {
    await PermissionService.openUsageAccessSettings();
    await _refreshStatuses();
  }

  Future<void> _requestOverlayPermission() async {
    await PermissionService.requestOverlay();
    await _refreshStatuses();
  }

  void _continue() {
    final allGranted =
        _cameraGranted && _notificationGranted && _usageAccessGranted && _overlayGranted;

    if (!allGranted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please grant all required permissions to continue.'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    // Proceed to setup
    Navigator.of(context).pushReplacementNamed('/onboarding/setup');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Permissions'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _refreshStatuses,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _PermissionCard(
                    icon: Icons.camera_alt,
                    title: 'Camera Access',
                    description: 'Required to detect and count your pushups.',
                    granted: _cameraGranted,
                    actionLabel: _cameraGranted ? 'Granted' : 'Request',
                    onAction: _cameraGranted ? null : _requestCoreRuntime,
                  ),
                  _PermissionCard(
                    icon: Icons.notifications,
                    title: 'Notifications',
                    description: 'Show time remaining updates as a persistent notification.',
                    granted: _notificationGranted,
                    actionLabel: _notificationGranted ? 'Granted' : 'Request',
                    onAction: _notificationGranted ? null : _requestCoreRuntime,
                  ),
                  _PermissionCard(
                    icon: Icons.bar_chart,
                    title: 'Usage Access',
                    description: 'Track when Instagram is being used.',
                    granted: _usageAccessGranted,
                    actionLabel: _usageAccessGranted ? 'Granted' : 'Open Settings',
                    onAction: _usageAccessGranted ? null : _openUsageAccessSettings,
                  ),
                  _PermissionCard(
                    icon: Icons.layers,
                    title: 'Display Over Other Apps',
                    description: 'Show block screen when time runs out.',
                    granted: _overlayGranted,
                    actionLabel: _overlayGranted ? 'Granted' : 'Request',
                    onAction: _overlayGranted ? null : _requestOverlayPermission,
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    height: 56,
                    child: ElevatedButton(
                      onPressed: _continue,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2196F3),
                        foregroundColor: Colors.white,
                        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                      child: const Text('Continue to Setup'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Center(
                    child: TextButton(
                      onPressed: _refreshStatuses,
                      child: const Text('Recheck Permissions'),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _PermissionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final bool granted;
  final String actionLabel;
  final VoidCallback? onAction;

  const _PermissionCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.granted,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 2,
      margin: const EdgeInsets.symmetric(vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: granted ? const Color(0xFF4CAF50) : const Color(0xFFF44336)),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: theme.textTheme.bodyMedium?.copyWith(color: Colors.black54),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: granted ? const Color(0x334CAF50) : const Color(0x33F44336),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          granted ? 'Granted' : 'Denied',
                          style: TextStyle(
                            color: granted ? const Color(0xFF2E7D32) : const Color(0xFFB71C1C),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: onAction,
                        child: Text(actionLabel),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}