import 'dart:async';
import 'dart:ui';
import 'package:flutter/services.dart';

import 'package:flutter/material.dart';
import 'dart:math' show min;

import '../services/stats_service.dart';
import '../services/time_bank_manager.dart';
import '../theme/app_theme.dart';
import '../widgets/gradient_background.dart';

class BlockOverlayScreen extends StatefulWidget {
  const BlockOverlayScreen({super.key});

  @override
  State<BlockOverlayScreen> createState() => _BlockOverlayScreenState();
}

class _BlockOverlayScreenState extends State<BlockOverlayScreen> {
  late StreamSubscription<int> _balanceSubscription;
  Timer? _resetTimer;

  int _remainingSeconds = 0;
  Duration _timeUntilReset = Duration.zero;
  int _pushupsToday = 0;
  bool _isUnlocking = false;
  String _blockedAppName = 'This app';

  @override
  void initState() {
    super.initState();
    _initOverlay();
  }

  Future<void> _initOverlay() async {
    _subscribeToBalance();
    await _refreshData();
    _startResetCountdown();
  }

  Future<void> _refreshData() async {
    final balance = await TimeBankManager.getBalanceSeconds();
    final resetDuration = await TimeBankManager.timeUntilNextReset();
    final pushupsToday = await StatsService.getTodayPushups();

    if (!mounted) return;
    setState(() {
      _remainingSeconds = balance;
      _timeUntilReset = resetDuration;
      _pushupsToday = pushupsToday;
    });
  }

  void _subscribeToBalance() {
    _balanceSubscription = TimeBankManager.balanceStream.listen((seconds) {
      if (!mounted) return;
      setState(() => _remainingSeconds = seconds);
      if (seconds > 0) {
        Navigator.of(context).maybePop();
      }
    });
  }

  void _startResetCountdown() {
    _resetTimer?.cancel();
    _resetTimer = Timer.periodic(const Duration(seconds: 1), (_) async {
      final duration = await TimeBankManager.timeUntilNextReset();
      if (!mounted) return;
      setState(() => _timeUntilReset = duration);
    });
  }

  @override
  void dispose() {
    _balanceSubscription.cancel();
    _resetTimer?.cancel();
    super.dispose();
  }

  Future<void> _handleDoPushups() async {
    if (_isUnlocking) return;
    setState(() => _isUnlocking = true);

    try {
      // First, dismiss the overlay completely by popping it
      if (mounted) {
        Navigator.of(context).pop(); // This closes this overlay activity

        // Wait a bit for overlay cleanup, then signal main activity to open exercise screen
        Future.delayed(const Duration(milliseconds: 300), () async {
          try {
            // Use method channel to signal main activity to navigate to exercise screen
            const MethodChannel overlayChannel = MethodChannel('com.fitscroll.app/overlay');
            await overlayChannel.invokeMethod('openExercise');
            debugPrint('[BlockOverlay] Navigation signal sent to main activity');
          } catch (e) {
            debugPrint('[BlockOverlay] Error signaling navigation: $e');
          }
        });
      }

      debugPrint('[BlockOverlay] Overlay dismissed successfully');
    } catch (e) {
      debugPrint('[BlockOverlay] Error during navigation: $e');
    } finally {
      if (mounted) {
        setState(() => _isUnlocking = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is Map && args['appName'] is String) {
      _blockedAppName = args['appName'] as String;
    }

    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;
    
    return Scaffold(
      backgroundColor: Colors.black,
      body: GradientBackground(
        overlay: const _AnimatedOverlayBackdrop(),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Locked app badge
                    _LockedAppBadge(appName: _blockedAppName),
                    const SizedBox(height: 20),
                    
                    // Main text
                    Text(
                      'You\'ve used all your time today',
                      style: AppTheme.heading2.copyWith(
                        fontSize: 28,
                        height: 1.2,
                      ),
                      textAlign: TextAlign.center,
                      softWrap: true,
                    ),
                    const SizedBox(height: 12),
                    
                    // Subtitle
                    Text(
                      'Earn more time with pushups to unlock $_blockedAppName.',
                      style: AppTheme.bodySmall.copyWith(
                        color: AppTheme.textGray500,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    
                    // Countdown card - compact
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: min(screenWidth - 48, 320),
                      ),
                      child: _CountdownCard(
                        remainingSeconds: _remainingSeconds,
                        resetDuration: _timeUntilReset,
                        pushupsToday: _pushupsToday,
                        isSmallScreen: screenHeight < 700,
                      ),
                    ),
                    const SizedBox(height: 24),
                    
                    // Action buttons - compact
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: min(screenWidth - 48, 320),
                      ),
                      child: _ActionButtons(
                        isUnlocking: _isUnlocking,
                        onDoPushups: _handleDoPushups,
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    // Footer quote
                    _Footer(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LockedAppBadge extends StatelessWidget {
  final String appName;

  const _LockedAppBadge({required this.appName});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 164,
      height: 164,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          colors: [Color(0xFF6A4CFF), Color(0xFF9F7BFF)],
        ),
        boxShadow: AppTheme.primaryGlow,
      ),
      child: Container(
        margin: const EdgeInsets.all(18),
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.black,
        ),
        child: const Icon(Icons.lock_outline, color: Colors.white, size: 48),
      ),
    );
  }
}

class _CountdownCard extends StatelessWidget {
  final int remainingSeconds;
  final Duration resetDuration;
  final int pushupsToday;
  final bool isSmallScreen;

  const _CountdownCard({
    required this.remainingSeconds,
    required this.resetDuration,
    required this.pushupsToday,
    required this.isSmallScreen,
  });

  @override
  Widget build(BuildContext context) {
    final minutes = (remainingSeconds / 60).floor();
    final seconds = remainingSeconds % 60;
    final timeEarned = '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    final resetString = _formatDuration(resetDuration);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTheme.radius3xl),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
        color: Colors.white.withOpacity(0.04),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _StatColumn(
                  label: 'Screen time earned',
                  value: timeEarned,
                  icon: Icons.timer_outlined,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatColumn(
                  label: 'Pushups today',
                  value: '$pushupsToday',
                  icon: Icons.fitness_center,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFFF8A65), Color(0xFFFF7043)],
              ),
              borderRadius: BorderRadius.circular(AppTheme.radius3xl),
            ),
            child: Row(
              children: [
                const Icon(Icons.schedule, color: Colors.white),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Next reset in',
                      style: AppTheme.bodySmall.copyWith(
                        color: Colors.white70,
                      ),
                    ),
                    Text(
                      resetString,
                      style: AppTheme.heading4.copyWith(color: Colors.white),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes % 60;
    final seconds = duration.inSeconds % 60;
    if (hours > 0) {
      return '${hours}h ${minutes.toString().padLeft(2, '0')}m';
    }
    return '${minutes.toString().padLeft(2, '0')}m ${seconds.toString().padLeft(2, '0')}s';
  }
}

class _StatColumn extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _StatColumn({required this.label, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.12),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(icon, color: Colors.white),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: AppTheme.bodySmall.copyWith(color: Colors.white70, fontSize: 13),
                softWrap: true,
                maxLines: 2,
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: AppTheme.heading4.copyWith(fontSize: 20, color: Colors.white),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ActionButtons extends StatelessWidget {
  final bool isUnlocking;
  final VoidCallback onDoPushups;

  const _ActionButtons({
    required this.isUnlocking,
    required this.onDoPushups,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: isUnlocking ? null : onDoPushups,
            style: AppTheme.primaryButtonStyleLarge.copyWith(
              backgroundColor: const MaterialStatePropertyAll(Color(0xFF6A4CFF)),
              foregroundColor: const MaterialStatePropertyAll(Colors.white),
            ),
            icon: isUnlocking
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.fitness_center),
            label: Text(
              isUnlocking ? 'Preparing camera...' : 'Do pushups to unlock',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ),
        const SizedBox(height: 12),
        TextButton(
          onPressed: () {
            // Pop the overlay and go to home screen
            Navigator.of(context).popUntil((route) => route.isFirst);
          },
          child: Text(
            'Come back later',
            style: AppTheme.bodySmall.copyWith(color: AppTheme.textGray500),
          ),
        ),
      ],
    );
  }
}

class _Footer extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Icon(Icons.local_fire_department, color: Colors.orangeAccent),
        const SizedBox(height: 8),
        Text(
          '"The pain you feel today will be the strength you feel tomorrow."',
          style: AppTheme.labelSmall.copyWith(color: AppTheme.textGray500),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class _AnimatedOverlayBackdrop extends StatefulWidget {
  const _AnimatedOverlayBackdrop();

  @override
  State<_AnimatedOverlayBackdrop> createState() => _AnimatedOverlayBackdropState();
}

class _AnimatedOverlayBackdropState extends State<_AnimatedOverlayBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 28),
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
              top: -160 + 90 * _controller.value,
              right: -130,
              child: _blurBlob(const Color(0xFF6A4CFF), 360),
            ),
            Positioned(
              bottom: -200 + 90 * (1 - _controller.value),
              left: -140,
              child: _blurBlob(const Color(0xFFFF7043), 320),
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
        filter: ImageFilter.blur(sigmaX: 110, sigmaY: 110),
        child: const SizedBox.expand(),
      ),
    );
  }
}
