import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class OnboardingProvider extends ChangeNotifier {
  static const String _keyOnboardingComplete = 'onboarding_complete';
  bool _isOnboardingComplete = false;
  bool _isLoading = true;

  bool get isOnboardingComplete => _isOnboardingComplete;
  bool get isLoading => _isLoading;

  OnboardingProvider() {
    _loadState();
  }

  Future<void> _loadState() async {
    final prefs = await SharedPreferences.getInstance();
    _isOnboardingComplete = prefs.getBool(_keyOnboardingComplete) ?? false;
    _isLoading = false;
    notifyListeners();
  }

  Future<void> completeOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyOnboardingComplete, true);
    _isOnboardingComplete = true;
    notifyListeners();
  }
  
  Future<void> saveGoals(int currentUsage, int targetUsage) async {
    // We could save these preferred values to shared preferences if needed later
    // For now, the screen consumes them and passes them to other services directly, 
    // but having this method keeps the API consistent.
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('onboarding_current_usage', currentUsage);
    await prefs.setInt('onboarding_target_usage', targetUsage);
    notifyListeners();
  }

  Future<void> resetOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyOnboardingComplete, false);
    _isOnboardingComplete = false;
    notifyListeners();
  }
}
