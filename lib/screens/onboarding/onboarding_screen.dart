import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../theme/app_theme.dart';
import '../../providers/onboarding_provider.dart';
import '../../services/blocked_apps_service.dart';
import 'steps/welcome_step.dart';
import 'steps/reality_check_step.dart';
import 'steps/goal_setting_step.dart';
import 'steps/permissions_step.dart';
import 'steps/block_list_step.dart';
import '../../services/stats_service.dart';
import '../../services/time_bank_manager.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  
  // State to collect data across steps
  int _currentUsage = 5;
  int _targetUsage = 2;
  List<String> _selectedApps = [];

  void _nextPage() {
    _pageController.nextPage(
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeInOut,
    );
  }

  Future<void> _completeOnboarding() async {
    // Save data
    final provider = Provider.of<OnboardingProvider>(context, listen: false);
    
    // Save usage goals
    await provider.saveGoals(_currentUsage, _targetUsage);
    await StatsService.setBaselineUsage(_currentUsage);
    await TimeBankManager.setDailyLimitMinutes(_targetUsage * 60);
    // Start with 0 minutes - user must earn time through pushups
    await TimeBankManager.setBalanceMinutes(0);
    
    // Note: Blocked apps are already saved by AppSelectionList in real-time
    // No need to save again here - removing this prevents overwriting with empty list
    
    // Mark onboarding as complete
    await provider.completeOnboarding();
    
    // Navigate to Dashboard (handled by main.dart based on provider state)
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Stack(
        children: [
          // Background Blobs
          Positioned(
            top: -100,
            left: -100,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.blue.withOpacity(0.2),
                boxShadow: [
                  BoxShadow(
                    color: Colors.blue.withOpacity(0.2),
                    blurRadius: 100,
                    spreadRadius: 50,
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            bottom: -100,
            right: -100,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppTheme.primary.withOpacity(0.2),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primary.withOpacity(0.2),
                    blurRadius: 100,
                    spreadRadius: 50,
                  ),
                ],
              ),
            ),
          ),

          // Content
          PageView(
            controller: _pageController,
            physics: const NeverScrollableScrollPhysics(), // Disable swipe
            onPageChanged: (index) => setState(() => _currentPage = index),
            children: [
              WelcomeStep(onNext: _nextPage),
              RealityCheckStep(
                onNext: _nextPage,
                onUsageChanged: (val) => setState(() => _currentUsage = val),
              ),
              GoalSettingStep(
                onNext: _nextPage,
                currentUsage: _currentUsage,
                onGoalChanged: (val) => setState(() => _targetUsage = val),
              ),
              PermissionsStep(onNext: _nextPage),
              BlockListStep(
                onComplete: _completeOnboarding,
                onAppsSelected: (apps) => setState(() => _selectedApps = apps),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
