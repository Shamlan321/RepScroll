import 'package:flutter/material.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/design_system/neon_button.dart';
import '../../../widgets/design_system/gradient_text.dart';

class WelcomeStep extends StatelessWidget {
  final VoidCallback onNext;

  const WelcomeStep({super.key, required this.onNext});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Logo Container
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: AppTheme.primaryGradient,
              boxShadow: [
                BoxShadow(
                  color: AppTheme.primary.withOpacity(0.4),
                  blurRadius: 40,
                  spreadRadius: 0,
                ),
              ],
            ),
            child: const Icon(
              Icons.monitor_heart_outlined,
              size: 48,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 32),
          
          // Title
          GradientText(
            'RepScroll',
            gradient: const LinearGradient(
              colors: [Colors.white, Color(0xFF94A3B8)],
            ),
            style: AppTheme.displayMedium,
          ),
          const SizedBox(height: 8),
          
          // Subtitle
          Text(
            'PushUp to Scroll Down',
            style: AppTheme.titleLarge.copyWith(
              color: AppTheme.primary,
              shadows: [
                Shadow(
                  color: AppTheme.primary.withOpacity(0.5),
                  blurRadius: 10,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          
          // Description
          Text(
            'Stop doomscrolling. Start earning your screen time with sweat.',
            textAlign: TextAlign.center,
            style: AppTheme.bodyLarge,
          ),
          const SizedBox(height: 48),
          
          // Button
          NeonButton(
            text: 'Get Started',
            icon: Icons.arrow_forward,
            onPressed: onNext,
            fullWidth: true,
          ),
        ],
      ),
    );
  }
}
