import 'dart:ui';

import 'package:flutter/material.dart';

import '../../services/time_bank_manager.dart';
import '../../theme/app_theme.dart';
import '../../widgets/gradient_background.dart';

class TargetScreenTimeScreen extends StatefulWidget {
  const TargetScreenTimeScreen({super.key});

  @override
  State<TargetScreenTimeScreen> createState() => _TargetScreenTimeScreenState();
}

class _TargetScreenTimeScreenState extends State<TargetScreenTimeScreen> {
  double _targetHours = 2.0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: GradientBackground(
        overlay: const _AnimatedTargetBackdrop(),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            child: Column(
              children: [
                const SizedBox(height: 24),
                _ProgressDots(currentStep: 4, totalSteps: 5),
                const SizedBox(height: 32),
                Text(
                  'What is your target screen time?',
                  style: AppTheme.heading2.copyWith(fontSize: 30),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(
                  'Set a realistic goal for your daily social media usage. You can always adjust this later as you build better habits.',
                  style: AppTheme.bodySmall.copyWith(color: AppTheme.textGray500),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 48),
                Container(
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
                      Text(
                        'Target daily screen time',
                        style: AppTheme.heading4,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        '${_targetHours.toStringAsFixed(1)} hours',
                        style: AppTheme.heading2.copyWith(fontSize: 36),
                      ),
                      Slider(
                        value: _targetHours,
                        min: 1,
                        max: 24,
                        divisions: 23,
                        label: '${_targetHours.toStringAsFixed(1)} hrs',
                        onChanged: (value) {
                          setState(() {
                            _targetHours = value;
                          });
                        },
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('1 hr', style: AppTheme.labelSmall.copyWith(color: AppTheme.textGray500)),
                          Text('24 hrs', style: AppTheme.labelSmall.copyWith(color: AppTheme.textGray500)),
                        ],
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      // Save the target hours as daily limit (convert hours to minutes)
                      await TimeBankManager.setDailyLimitMinutes((_targetHours * 60).round());
                      if (!mounted) return;
                      Navigator.of(context).pushNamed('/onboarding/app-selection');
                    },
                    style: AppTheme.primaryButtonStyleLarge.copyWith(
                      backgroundColor: const MaterialStatePropertyAll(Color(0xFF6A4CFF)),
                      foregroundColor: const MaterialStatePropertyAll(Colors.white),
                    ),
                    child: const Text('Next'),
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

class _AnimatedTargetBackdrop extends StatefulWidget {
  const _AnimatedTargetBackdrop();

  @override
  State<_AnimatedTargetBackdrop> createState() => _AnimatedTargetBackdropState();
}

class _AnimatedTargetBackdropState extends State<_AnimatedTargetBackdrop>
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
              top: -160 + 80 * _controller.value,
              left: -150,
              child: _blurBlob(const Color(0xFF6A4CFF), 340),
            ),
            Positioned(
              bottom: -200 + 90 * (1 - _controller.value),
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