import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/time_bank_manager.dart';
import '../services/app_usage_monitor.dart';
import '../services/notification_service.dart';

class BlockOverlayScreen extends StatefulWidget {
  const BlockOverlayScreen({super.key});

  @override
  State<BlockOverlayScreen> createState() => _BlockOverlayScreenState();
}

class _BlockOverlayScreenState extends State<BlockOverlayScreen> {
  late StreamSubscription<int> _balanceSubscription;
  int _remainingSeconds = 0;
  bool _isUnlocking = false;

  @override
  void initState() {
    super.initState();
    _subscribeToTimeUpdates();
    _initializeRemainingTime();
  }

  @override
  void dispose() {
    _balanceSubscription.cancel();
    super.dispose();
  }

  void _subscribeToTimeUpdates() {
    _balanceSubscription = TimeBankManager.balanceStream.listen((seconds) {
      if (mounted) {
        setState(() {
          _remainingSeconds = seconds;
        });
        
        // If time has been earned, close the overlay
        if (seconds > 0) {
          _handleTimeEarned();
        }
      }
    });
  }

  Future<void> _initializeRemainingTime() async {
    final currentBalance = await TimeBankManager.getBalanceSeconds();
    setState(() {
      _remainingSeconds = currentBalance;
    });
  }

  void _handleTimeEarned() {
    // Close the overlay when time is earned
    Navigator.of(context).pop();
    NotificationService.cancelNotification();
  }

  Future<void> _handleDoPushups() async {
    if (_isUnlocking) return;
    
    setState(() {
      _isUnlocking = true;
    });
    
    // Navigate to exercise screen
    final result = await Navigator.of(context).pushNamed('/exercise');
    
    setState(() {
      _isUnlocking = false;
    });
    
    // If pushups were completed successfully, the balance stream will update
    // and _handleTimeEarned will be called automatically
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D0D),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E1E1E),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(
                    Icons.lock_rounded,
                    size: 48,
                    color: Color(0xFFFF5252),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  "Time's up",
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'You’ve used all your Instagram time for today.',
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: Colors.white70,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                _TimeBadge(remainingSeconds: _remainingSeconds),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton.icon(
                    onPressed: _isUnlocking ? null : _handleDoPushups,
                    icon: _isUnlocking 
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.fitness_center),
                    label: Text(_isUnlocking ? 'Loading...' : 'Do pushups to earn time'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2196F3),
                      foregroundColor: Colors.white,
                      textStyle: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: _isUnlocking ? null : () {
                    // Only allow closing if time has been earned
                    if (_remainingSeconds > 0) {
                      Navigator.of(context).maybePop();
                    } else {
                      // Show message that they need to earn time first
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Complete pushups to earn time first!'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  },
                  child: const Text(
                    'Close',
                    style: TextStyle(color: Colors.white70),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'This blocking overlay will appear automatically when your balance hits zero.',
                  style: theme.textTheme.bodySmall?.copyWith(color: Colors.white38),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TimeBadge extends StatelessWidget {
  final int remainingSeconds;
  
  const _TimeBadge({required this.remainingSeconds});

  @override
  Widget build(BuildContext context) {
    // Format time in MM:SS format
    int minutes = remainingSeconds ~/ 60;
    int seconds = remainingSeconds % 60;
    String timeFormatted = '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    
    // Determine color based on remaining time
    Color textColor = remainingSeconds <= 60 ? Colors.red : Colors.white70;
    Color iconColor = remainingSeconds <= 60 ? Colors.red : Colors.white70;
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0x22FFFFFF)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.timer, size: 18, color: iconColor),
          const SizedBox(width: 8),
          Text(
            'Time earned: $timeFormatted',
            style: TextStyle(color: textColor, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}