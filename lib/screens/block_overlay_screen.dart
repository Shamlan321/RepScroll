import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';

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
    await Navigator.of(context).pushNamed('/exercise');
    await _refreshData();
    setState(() => _isUnlocking = false);
  }

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is Map && args['appName'] is String) {
      _blockedAppName = args['appName'] as String;
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: GradientBackground(
        overlay: const _AnimatedOverlayBackdrop(),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Spacer(),
                _LockedAppBadge(appName: _blockedAppName),
                const SizedBox(height: 24),
                Text(
                  'You’ve used all your time today',
                  style: AppTheme.heading2.copyWith(fontSize: 34),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(
                  'Earn more time with pushups to unlock $_blockedAppName.',
                  style: AppTheme.bodySmall.copyWith(
                    color: AppTheme.textGray500,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 28),
                _CountdownCard(
                  remainingSeconds: _remainingSeconds,
                  resetDuration: _timeUntilReset,
                  pushupsToday: _pushupsToday,
                ),
                const SizedBox(height: 28),
                _ActionButtons(
                  isUnlocking: _isUnlocking,
                  onDoPushups: _handleDoPushups,
                ),
                const SizedBox(height: 28),
                _Footer(),
                const Spacer(),
              ],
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
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: 164,
          height: 164,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              colors: [Color(0xFF6A4CFF), Color(0xFF9F7BFF)],
            ),
            boxShadow: AppTheme.primaryGlow,
          ),
        ),
        Container(
          width: 128,
          height: 128,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(36),
            color: Colors.black.withOpacity(0.85),
          ),
          child: const Icon(Icons.lock_outline, color: Colors.white, size: 48),
        ),
        Positioned(
          bottom: -24,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.08),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: Colors.white.withOpacity(0.12)),
            ),
            child: Text(
              '$appName locked',
              style: AppTheme.bodySmall.copyWith(color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }
}

class _CountdownCard extends StatelessWidget {
  final int remainingSeconds;
  final Duration resetDuration;
  final int pushupsToday;

  const _CountdownCard({
    required this.remainingSeconds,
    required this.resetDuration,
    required this.pushupsToday,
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
            children: [
              _StatColumn(
                label: 'Screen time earned',
                value: timeEarned,
                icon: Icons.timer_outlined,
              ),
              _StatColumn(
                label: 'Pushups today',
                value: '$pushupsToday',
                icon: Icons.fitness_center,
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
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: AppTheme.bodySmall.copyWith(color: Colors.white70),
            ),
            Text(
              value,
              style: AppTheme.heading4.copyWith(fontSize: 22, color: Colors.white),
            ),
          ],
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
          onPressed: () => Navigator.of(context).maybePop(),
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