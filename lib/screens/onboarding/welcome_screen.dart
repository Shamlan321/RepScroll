import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: AppTheme.welcomeGradient,
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppTheme.spacing8, vertical: AppTheme.spacing16),
            child: Column(
              children: [
                const Spacer(),
                // Icon with glow effect
                Stack(
                  alignment: Alignment.center,
                  children: [
                    // Glow effect
                    Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.primaryAccent.withOpacity(0.3),
                            blurRadius: 40,
                            spreadRadius: 10,
                          ),
                        ],
                      ),
                    ),
                    // Icon (using Material Icons fitness_center as dumbbell)
                    Icon(
                      Icons.fitness_center,
                      size: 96,
                      color: AppTheme.primaryAccent,
                    ),
                  ],
                ),
                const SizedBox(height: AppTheme.spacing8),
                // App Name
                Text(
                  'RepScroll',
                  style: AppTheme.heading1,
                ),
                const SizedBox(height: AppTheme.spacing6),
                // Tagline
                Text(
                  'Earn Your Scroll.\nOne Rep at a Time.',
                  textAlign: TextAlign.center,
                  style: AppTheme.bodyLarge.copyWith(
                    color: AppTheme.textGray400,
                  ),
                ),
                const Spacer(),
                // Get Started Button
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).pushNamed('/onboarding/permissions');
                    },
                    style: AppTheme.primaryButtonStyleLarge.copyWith(
                      shadowColor: WidgetStateProperty.all(AppTheme.primaryAccent.withOpacity(0.3)),
                    ),
                    child: Text(
                      'Get Started',
                      style: AppTheme.labelLarge,
                    ),
                  ),
                ),
                const SizedBox(height: AppTheme.spacing4),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
