import 'dart:async';
import 'dart:ui';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'dart:math' show min;

import '../services/stats_service.dart';
import '../services/time_bank_manager.dart';
import '../services/app_usage_monitor.dart';
import '../theme/app_theme.dart';
import '../widgets/design_system/neon_button.dart';
import '../widgets/design_system/glass_container.dart';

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
  int _timeEarnedToday = 0;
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
    final timeEarned = await StatsService.getTodayTimeEarned();

    if (!mounted) return;
    setState(() {
      _remainingSeconds = balance;
      _timeUntilReset = resetDuration;
      _pushupsToday = pushupsToday;
      _timeEarnedToday = timeEarned;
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
      // Mark exercise as active so AppUsageMonitor doesn't immediately block us again
      AppUsageMonitor.setExerciseScreenActive(true);

      if (mounted) {
        // Navigate directly to exercise screen, replacing the block screen
        // We don't need to call native 'openExercise' because we are already in Flutter
        Navigator.of(context).pushReplacementNamed('/exercise');
      }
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

    final screenWidth = MediaQuery.of(context).size.width;
    
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Stack(
        children: [
          // Background Gradient
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.black,
                    AppTheme.primary.withOpacity(0.1),
                    Colors.black,
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ),
          
          SafeArea(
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
                      const SizedBox(height: 32),
                      
                      // Main text
                      Text(
                        "Time's Up",
                        style: AppTheme.displayMedium.copyWith(
                          color: Colors.white,
                          shadows: [
                            Shadow(
                              color: AppTheme.primary.withOpacity(0.5),
                              blurRadius: 20,
                            ),
                          ],
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      
                      // Subtitle
                      Text(
                        'You need to earn more time to use $_blockedAppName.',
                        style: AppTheme.bodyLarge.copyWith(
                          color: AppTheme.textSecondary,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 48),
                      
                      // Countdown card
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: min(screenWidth - 48, 360),
                        ),
                        child: GlassContainer(
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  _StatItem(
                                    label: 'Earned Today',
                                    value: _formatDuration(_timeEarnedToday * 60),
                                    icon: Icons.timer,
                                  ),
                                  _StatItem(
                                    label: 'Pushups',
                                    value: '$_pushupsToday',
                                    icon: Icons.bolt,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 24),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppTheme.surfaceHighlight,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(Icons.refresh, color: AppTheme.textSecondary, size: 16),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Resets in ${_formatDurationSeconds(_timeUntilReset.inSeconds)}',
                                      style: AppTheme.bodyMedium,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 32),
                      
                      // Action buttons
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: min(screenWidth - 48, 360),
                        ),
                        child: Column(
                          children: [
                            NeonButton(
                              text: _isUnlocking ? 'Opening...' : 'Unlock with Pushups',
                              icon: Icons.lock_open,
                              onPressed: _handleDoPushups,
                              fullWidth: true,
                              isLoading: _isUnlocking,
                            ),
                            const SizedBox(height: 16),
                            TextButton(
                              onPressed: () {
                                Navigator.of(context).popUntil((route) => route.isFirst);
                              },
                              child: Text(
                                'Close App',
                                style: AppTheme.bodyMedium.copyWith(color: AppTheme.textDim),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDuration(int seconds) {
    final minutes = seconds ~/ 60;
    return '${minutes}m';
  }

  String _formatDurationSeconds(int totalSeconds) {
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    if (hours > 0) {
      return '${hours}h ${minutes}m';
    }
    return '${minutes}m';
  }
}

class _LockedAppBadge extends StatelessWidget {
  final String appName;

  const _LockedAppBadge({required this.appName});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 120,
      height: 120,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: AppTheme.primaryGradient,
        boxShadow: [
          BoxShadow(
            color: AppTheme.primary.withOpacity(0.4),
            blurRadius: 30,
            spreadRadius: 10,
          ),
        ],
      ),
      child: Center(
        child: Container(
          width: 116,
          height: 116,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: AppTheme.background,
          ),
          child: const Icon(
            Icons.lock_outline,
            color: Colors.white,
            size: 48,
          ),
        ),
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _StatItem({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 14, color: AppTheme.textDim),
            const SizedBox(width: 4),
            Text(label, style: AppTheme.labelLarge.copyWith(color: AppTheme.textDim, fontSize: 12)),
          ],
        ),
        const SizedBox(height: 4),
        Text(value, style: AppTheme.headlineMedium),
      ],
    );
  }
}
