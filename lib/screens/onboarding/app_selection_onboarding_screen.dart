import 'package:flutter/material.dart';

import '../../services/app_usage_monitor.dart';
import '../../services/onboarding_service.dart';
import '../app_selection_screen.dart';

class AppSelectionOnboardingScreen extends StatefulWidget {
  const AppSelectionOnboardingScreen({super.key});

  @override
  State<AppSelectionOnboardingScreen> createState() => _AppSelectionOnboardingScreenState();
}

class _AppSelectionOnboardingScreenState extends State<AppSelectionOnboardingScreen> {
  @override
  Widget build(BuildContext context) {
    return AppSelectionScreen(
      onComplete: () async {
        // Mark onboarding as completed
        await OnboardingService.completeOnboarding();
        // Start app monitoring
        AppUsageMonitor.start();
        if (!mounted) return;
        // Navigate to dashboard
        Navigator.of(context).pushReplacementNamed('/dashboard');
      },
    );
  }
}


