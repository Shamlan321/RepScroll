import 'package:flutter/material.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/design_system/neon_button.dart';
import '../../../widgets/design_system/glass_container.dart';
import '../../../services/permission_service.dart';

class PermissionsStep extends StatefulWidget {
  final VoidCallback onNext;

  const PermissionsStep({super.key, required this.onNext});

  @override
  State<PermissionsStep> createState() => _PermissionsStepState();
}

class _PermissionsStepState extends State<PermissionsStep> with WidgetsBindingObserver {
  bool _cameraGranted = false;
  bool _overlayGranted = false;
  bool _usageGranted = false;
  bool _notificationGranted = false;
  bool _accessibilityGranted = false;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkPermissions();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkPermissions();
    }
  }

  Future<void> _checkPermissions() async {
    if (!mounted) return;
    setState(() => _checking = true);
    
    // Check all permissions
    final camera = await PermissionService.isCameraPermissionGranted();
    final overlay = await PermissionService.isOverlayPermissionGranted();
    final usage = await PermissionService.isUsagePermissionGranted();
    final notification = await PermissionService.isNotificationPermissionGranted();
    final accessibility = await PermissionService.isAccessibilityGranted();

    if (mounted) {
      setState(() {
        _cameraGranted = camera;
        _overlayGranted = overlay;
        _usageGranted = usage;
        _notificationGranted = notification;
        _accessibilityGranted = accessibility;
        _checking = false;
      });
    }
  }

  Future<void> _requestPermission(String type) async {
    switch (type) {
      case 'camera':
        await PermissionService.requestCameraPermission();
        break;
      case 'overlay':
        await PermissionService.requestOverlayPermission();
        break;
      case 'usage':
        await PermissionService.requestUsagePermission();
        break;
      case 'notification':
        await PermissionService.requestNotificationPermission();
        break;
      case 'accessibility':
        await PermissionService.requestAccessibilityPermission();
        break;
    }
    // _checkPermissions will be called automatically by didChangeAppLifecycleState when returning
    // but we can also call it here for immediate feedback if dialogs are used
  }

  @override
  Widget build(BuildContext context) {
    final allGranted = _cameraGranted && _overlayGranted && _usageGranted && _notificationGranted && _accessibilityGranted;

    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 48),
          Text(
            'Power Up',
            style: AppTheme.headlineLarge,
          ),
          const SizedBox(height: 8),
          Text(
            'We need these permissions to keep you honest.',
            style: AppTheme.bodyLarge,
          ),
          const SizedBox(height: 32),
          
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                _PermissionRow(
                  title: 'Camera Access',
                  description: 'To track your pushups using AI.',
                  icon: Icons.camera_alt_outlined,
                  granted: _cameraGranted,
                  onToggle: () => _requestPermission('camera'),
                ),
                const SizedBox(height: 16),
                _PermissionRow(
                  title: 'Display Over Apps',
                  description: "To show the 'Time's Up' shield.",
                  icon: Icons.layers_outlined,
                  granted: _overlayGranted,
                  onToggle: () => _requestPermission('overlay'),
                ),
                const SizedBox(height: 16),
                _PermissionRow(
                  title: 'Usage Access',
                  description: 'To measure your screen time.',
                  icon: Icons.data_usage_outlined,
                  granted: _usageGranted,
                  onToggle: () => _requestPermission('usage'),
                ),
                const SizedBox(height: 16),
                _PermissionRow(
                  title: 'Notifications',
                  description: 'For streak alerts and motivation.',
                  icon: Icons.notifications_outlined,
                  granted: _notificationGranted,
                  onToggle: () => _requestPermission('notification'),
                ),
                const SizedBox(height: 16),
                _PermissionRow(
                  title: 'Accessibility Service',
                  description: 'To block apps instantly.',
                  icon: Icons.accessibility_new_outlined,
                  granted: _accessibilityGranted,
                  onToggle: () => _requestPermission('accessibility'),
                ),
              ],
            ),
          ),
          
          NeonButton(
            text: 'Grant & Continue',
            onPressed: widget.onNext, // Allow continue even if not all granted for now, or enforce?
            // onPressed: allGranted ? widget.onNext : () {}, // Enforce later if needed
            fullWidth: true,
            isPrimary: allGranted,
          ),
        ],
      ),
    );
  }
}

class _PermissionRow extends StatelessWidget {
  final String title;
  final String description;
  final IconData icon;
  final bool granted;
  final VoidCallback onToggle;

  const _PermissionRow({
    required this.title,
    required this.description,
    required this.icon,
    required this.granted,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return GlassContainer(
      padding: const EdgeInsets.all(16),
      onTap: onToggle,
      borderRadius: BorderRadius.circular(16),
      borderColor: granted ? AppTheme.success.withOpacity(0.5) : null,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: granted ? AppTheme.success.withOpacity(0.2) : AppTheme.surfaceHighlight,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: granted ? AppTheme.success : AppTheme.textSecondary,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTheme.titleLarge.copyWith(fontSize: 16),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: AppTheme.bodyMedium.copyWith(fontSize: 12),
                ),
              ],
            ),
          ),
          Switch(
            value: granted,
            onChanged: (_) => onToggle(),
            activeColor: AppTheme.success,
            activeTrackColor: AppTheme.success.withOpacity(0.3),
          ),
        ],
      ),
    );
  }
}
