import 'dart:ui';

import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../widgets/gradient_background.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: GradientBackground(
        overlay: const _AnimatedWelcomeBackdrop(),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => Navigator.of(context).pushNamed('/onboarding/permissions'),
                    child: Text(
                      'Skip',
                      style: AppTheme.bodySmall.copyWith(
                        color: AppTheme.textGray500,
                      ),
                    ),
                  ),
                ),
                const Spacer(),
                _HeroIcon(),
                const SizedBox(height: 32),
                Text(
                  'Scrolling is stealing your life',
                  textAlign: TextAlign.center,
                  style: AppTheme.heading2.copyWith(fontSize: 36),
                ),
                const SizedBox(height: 16),
                Text(
                  'The average person spends 3+ hours daily on social media. That’s 45 days a year. Let’s take that time back.',
                  textAlign: TextAlign.center,
                  style: AppTheme.bodySmall.copyWith(
                    color: AppTheme.textGray500,
                  ),
                ),
                const Spacer(),
                _ProgressDots(currentStep: 1, totalSteps: 3),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).pushNamed('/onboarding/permissions'),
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

class _HeroIcon extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: 200,
          height: 200,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              colors: [Color(0xFF6A4CFF), Color(0xFF7F78FF)],
            ),
            boxShadow: AppTheme.primaryGlow,
          ),
        ),
        Container(
          width: 140,
          height: 140,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(36),
            color: Colors.black.withOpacity(0.85),
          ),
          child: const Icon(Icons.fitness_center, size: 64, color: Colors.white),
        ),
      ],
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

class _AnimatedWelcomeBackdrop extends StatefulWidget {
  const _AnimatedWelcomeBackdrop();

  @override
  State<_AnimatedWelcomeBackdrop> createState() => _AnimatedWelcomeBackdropState();
}

class _AnimatedWelcomeBackdropState extends State<_AnimatedWelcomeBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 26),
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
              left: -140,
              child: _blurBlob(const Color(0xFF6A4CFF), 360),
            ),
            Positioned(
              bottom: -200 + 90 * (1 - _controller.value),
              right: -160,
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
