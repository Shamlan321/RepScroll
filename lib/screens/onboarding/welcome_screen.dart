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
                const Spacer(),
                _HeroIcon(),
                const SizedBox(height: 32),
                Text(
                  'Push Up to Scroll Down',
                  textAlign: TextAlign.center,
                  style: AppTheme.heading2.copyWith(fontSize: 36),
                ),
                const SizedBox(height: 16),
                Text(
                  'Transform your screen time into fitness time. Earn minutes on social media by doing real pushups.',
                  textAlign: TextAlign.center,
                  style: AppTheme.bodySmall.copyWith(
                    color: AppTheme.textGray500,
                  ),
                ),
                const SizedBox(height: 32),
                _FeatureList(),
                const Spacer(),
                _ProgressDots(currentStep: 1, totalSteps: 5),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).pushNamed('/onboarding/permissions'),
                    style: AppTheme.primaryButtonStyleLarge.copyWith(
                      backgroundColor: const MaterialStatePropertyAll(Color(0xFF6A4CFF)),
                      foregroundColor: const MaterialStatePropertyAll(Colors.white),
                    ),
                    child: const Text('Get Started'),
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

class _FeatureList extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final features = [
      _FeatureItem(
        icon: Icons.fitness_center,
        text: 'AI-powered pushup tracking',
      ),
      _FeatureItem(
        icon: Icons.timer,
        text: 'Earn screen time through exercise',
      ),
      _FeatureItem(
        icon: Icons.block,
        text: 'Smart app blocking when time runs out',
      ),
    ];

    return Column(
      children: features.map((feature) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              feature.icon,
              color: AppTheme.primaryAccent,
              size: 20,
            ),
            const SizedBox(width: 12),
            Flexible(
              child: Text(
                feature.text,
                style: AppTheme.bodySmall.copyWith(
                  color: AppTheme.textGray500,
                ),
                overflow: TextOverflow.ellipsis,
                maxLines: 2,
              ),
            ),
          ],
        ),
      )).toList(),
    );
  }
}

class _FeatureItem {
  final IconData icon;
  final String text;

  _FeatureItem({required this.icon, required this.text});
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
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.transparent,
          ),
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Image.asset(
              'assets/images/RepScroll_logo.png',
              fit: BoxFit.contain,
            ),
          ),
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
