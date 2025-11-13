import 'package:flutter/material.dart';
import '../../services/permission_service.dart';
import '../../theme/app_theme.dart';

class PermissionsScreen extends StatefulWidget {
  const PermissionsScreen({super.key});

  @override
  State<PermissionsScreen> createState() => _PermissionsScreenState();
}

class _PermissionsScreenState extends State<PermissionsScreen> {
  bool _cameraGranted = false;
  bool _notificationGranted = false;
  bool _overlayGranted = false;
  bool _accessibilityGranted = false;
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
      _overlayGranted = summary['overlay'] ?? false;
      _accessibilityGranted = summary['accessibility'] ?? false;
      _loading = false;
    });
  }

  Future<void> _requestCoreRuntime() async {
    await PermissionService.requestCoreRuntimePermissions();
    await _refreshStatuses();
  }

  Future<void> _requestOverlayPermission() async {
    await PermissionService.requestOverlay();
    await _refreshStatuses();
  }

  Future<void> _requestAccessibilityPermission() async {
    await PermissionService.openAccessibilitySettings();
    await _refreshStatuses();
  }

  void _continue() {
    final allGranted =
        _cameraGranted && _notificationGranted && _overlayGranted && _accessibilityGranted;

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
    return Scaffold(
      backgroundColor: AppTheme.primaryBackground,
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.spacing6,
                  vertical: AppTheme.spacing16,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header
                    Text(
                      'We Need a Few\nPermissions',
                      style: AppTheme.heading3,
                    ),
                    const SizedBox(height: AppTheme.spacing8),
                    // Permissions List
                    Expanded(
                      child: ListView(
                        children: [
                          _PermissionCard(
                            icon: Icons.camera_alt,
                            title: 'Camera Access',
                            description: 'To count pushups',
                            granted: _cameraGranted,
                            onAction: _cameraGranted ? null : _requestCoreRuntime,
                          ),
                          const SizedBox(height: AppTheme.spacing4),
                          _PermissionCard(
                            icon: Icons.layers,
                            title: 'Display Over Apps',
                            description: 'To block Instagram',
                            granted: _overlayGranted,
                            onAction: _overlayGranted ? null : _requestOverlayPermission,
                          ),
                          const SizedBox(height: AppTheme.spacing4),
                          _PermissionCard(
                            icon: Icons.accessibility_new,
                            title: 'Accessibility Service',
                            description: 'Detect when Instagram opens',
                            granted: _accessibilityGranted,
                            onAction: _accessibilityGranted ? null : _requestAccessibilityPermission,
                          ),
                          const SizedBox(height: AppTheme.spacing4),
                          _PermissionCard(
                            icon: Icons.notifications,
                            title: 'Notifications',
                            description: 'Show time remaining',
                            granted: _notificationGranted,
                            onAction: _notificationGranted ? null : _requestCoreRuntime,
                          ),
                          const SizedBox(height: AppTheme.spacing4),
                          _PermissionCard(
                            icon: Icons.battery_charging_full,
                            title: 'Background Running',
                            description: 'Keep monitoring',
                            granted: true, // This is typically granted by default
                            onAction: null,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacing8),
                    // Continue Button
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: _continue,
                        style: AppTheme.primaryButtonStyleLarge,
                        child: Text(
                          'Continue',
                          style: AppTheme.labelLarge,
                        ),
                      ),
                    ),
                  ],
                ),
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
  final VoidCallback? onAction;

  const _PermissionCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.granted,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AppTheme.cardDecoration,
      padding: const EdgeInsets.all(20), // spacing5 equivalent
      child: Row(
        children: [
          // Icon Container
          Container(
            padding: const EdgeInsets.all(AppTheme.spacing3),
            decoration: AppTheme.iconContainerDecoration,
            child: Icon(
              icon,
              size: 24,
              color: AppTheme.primaryAccent,
            ),
          ),
          const SizedBox(width: AppTheme.spacing4),
          // Text Content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTheme.bodySmall.copyWith(
                    color: AppTheme.textWhite,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: AppTheme.labelSmall.copyWith(
                    color: AppTheme.textGray400,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          // Check Mark
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppTheme.successGreen,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check,
              size: 16,
              color: AppTheme.textBlack,
            ),
          ),
        ],
      ),
    );
  }
}
