import 'dart:ui';

import 'package:flutter/material.dart';

import '../../services/permission_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/gradient_background.dart';

class PermissionsScreen extends StatefulWidget {
  const PermissionsScreen({super.key});

  @override
  State<PermissionsScreen> createState() => _PermissionsScreenState();
}

class _PermissionsScreenState extends State<PermissionsScreen> with WidgetsBindingObserver {
  bool _cameraGranted = false;
  bool _notificationGranted = false;
  bool _overlayGranted = false;
  bool _usageAccessGranted = false; // NEW: Usage Access instead of Accessibility
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshStatuses();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Refresh permissions when user returns from system settings
      _refreshStatuses();
    }
  }

  Future<void> _refreshStatuses() async {
    setState(() => _loading = true);
    final summary = await PermissionService.statusSummary();
    if (!mounted) return;
    setState(() {
      _cameraGranted = summary['camera'] ?? false;
      _notificationGranted = summary['notification'] ?? false;
      _overlayGranted = summary['overlay'] ?? false;
      _usageAccessGranted = summary['usage_access'] ?? false; // Changed from accessibility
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

  Future<void> _requestUsageAccessPermission() async {
    await PermissionService.openUsageAccessSettings();
    await _refreshStatuses();
  }

  void _continue() {
    final allGranted = _cameraGranted &&
        _notificationGranted &&
        _overlayGranted &&
        _usageAccessGranted; // Changed from accessibility

    if (!allGranted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please grant all required permissions to continue.'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    Navigator.of(context).pushNamed('/onboarding/daily-usage');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: GradientBackground(
        overlay: const _AnimatedPermissionsBackdrop(),
        child: SafeArea(
          child: _loading
              ? const Center(
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation(AppTheme.primaryAccent),
                  ),
                )
              : Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
                  child: Column(
                    children: [
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () => Navigator.of(context).pushNamed('/onboarding'),
                          child: Text(
                            'Back',
                            style: AppTheme.bodySmall.copyWith(
                              color: AppTheme.textGray500,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      _ProgressDots(currentStep: 2, totalSteps: 5),
                      const SizedBox(height: 32),
                      Text(
                        'Grant a few permissions',
                        style: AppTheme.heading2.copyWith(fontSize: 30),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'RepScroll needs a handful of permissions to detect usage and count your pushups automatically.',
                        style: AppTheme.bodySmall.copyWith(
                          color: AppTheme.textGray500,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 24),
                      Expanded(
                        child: ListView(
                          children: [
                            _PermissionCard(
                              title: 'Camera Access',
                              description: 'So we can count your pushups with AI.',
                              granted: _cameraGranted,
                              onAction: _cameraGranted ? null : _requestCoreRuntime,
                              gradient: const [Color(0xFF6A4CFF), Color(0xFF8B5DFF)],
                              icon: Icons.fitness_center,
                            ),
                            const SizedBox(height: 16),
                            _PermissionCard(
                              title: 'Display over apps',
                              description: 'Show the blocking overlay when time runs out.',
                              granted: _overlayGranted,
                              onAction: _overlayGranted ? null : _requestOverlayPermission,
                              gradient: const [Color(0xFF00B4D8), Color(0xFF0096C7)],
                              icon: Icons.layers,
                            ),
                            const SizedBox(height: 16),
                            _PermissionCard(
                              title: 'Usage Access',
                              description: 'Track which app is currently in foreground (REQUIRED for app blocking).',
                              granted: _usageAccessGranted,
                              onAction: _usageAccessGranted ? null : _requestUsageAccessPermission,
                              gradient: const [Color(0xFFFF8A65), Color(0xFFFF7043)],
                              icon: Icons.phone_android,
                            ),
                            const SizedBox(height: 16),
                            _PermissionCard(
                              title: 'Notifications',
                              description: 'Keep countdowns and reminders updated.',
                              granted: _notificationGranted,
                              onAction: _notificationGranted ? null : _requestCoreRuntime,
                              gradient: const [Color(0xFF34D399), Color(0xFF10B981)],
                              icon: Icons.notifications_active_outlined,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _continue,
                          style: AppTheme.primaryButtonStyleLarge.copyWith(
                            backgroundColor: const MaterialStatePropertyAll(Color(0xFF6A4CFF)),
                            foregroundColor: const MaterialStatePropertyAll(Colors.white),
                          ),
                          child: const Text('Continue'),
                        ),
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}

class _PermissionCard extends StatelessWidget {
  final String title;
  final String description;
  final bool granted;
  final VoidCallback? onAction;
  final List<Color> gradient;
  final IconData icon;

  const _PermissionCard({
    required this.title,
    required this.description,
    required this.granted,
    required this.onAction,
    required this.gradient,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTheme.radius3xl),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradient.map((c) => c.withOpacity(0.8)).toList(),
        ),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.12),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: Colors.white),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTheme.bodySmall.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  description,
                  style: AppTheme.labelSmall.copyWith(
                    color: Colors.white70,
                  ),
                ),
                if (!granted)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: OutlinedButton(
                      onPressed: onAction,
                      style: AppTheme.outlineButtonStyle.copyWith(
                        foregroundColor: const MaterialStatePropertyAll(Colors.white),
                        side: const MaterialStatePropertyAll(
                          BorderSide(color: Colors.white54),
                        ),
                      ),
                      child: const Text('Grant permission'),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Icon(
            granted ? Icons.check_circle : Icons.radio_button_unchecked,
            color: granted ? Colors.white : Colors.white54,
          ),
        ],
      ),
    );
  }
}

class _ProgressDots extends StatelessWidget {
  final int currentStep;
  final int totalSteps;

  const _ProgressDots({required this.currentStep, required this.totalSteps});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(totalSteps, (index) {
        final active = index + 1 == currentStep;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          margin: const EdgeInsets.symmetric(horizontal: 6),
          width: active ? 24 : 8,
          height: 8,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: active ? AppTheme.primaryAccent : Colors.white.withOpacity(0.2),
          ),
        );
      }),
    );
  }
}

class _AnimatedPermissionsBackdrop extends StatefulWidget {
  const _AnimatedPermissionsBackdrop();

  @override
  State<_AnimatedPermissionsBackdrop> createState() => _AnimatedPermissionsBackdropState();
}

class _AnimatedPermissionsBackdropState extends State<_AnimatedPermissionsBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 24),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Stack(
          children: [
            Positioned(
              top: -180 + 90 * _controller.value,
              left: -150,
              child: _blurBlob(const Color(0xFF6A4CFF), 340),
            ),
            Positioned(
              bottom: -200 + 100 * (1 - _controller.value),
              right: -150,
              child: _blurBlob(const Color(0xFF00B4D8), 320),
            ),
          ],
        );
      },
    );
  }

  Widget _blurBlob(Color color, double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withOpacity(0.22),
      ),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 120, sigmaY: 120),
        child: const SizedBox.expand(),
      ),
    );
  }
}
