import 'dart:async';
import 'package:flutter/material.dart';
import '../services/app_usage_monitor.dart';
import '../services/onboarding_service.dart';
import '../services/time_bank_manager.dart';
import '../services/notification_service.dart';
import '../theme/app_theme.dart';
import '../widgets/gradient_background.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  String _status = 'Loading...';
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  double _progress = 0.0;

  @override
  void initState() {
    super.initState();
    _setupAnimation();
    _bootstrap();
  }

  void _setupAnimation() {
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _updateProgress(double progress, String status) {
    if (!mounted) return;
    setState(() {
      _progress = progress;
      _status = status;
    });
  }

  Future<void> _bootstrap() async {
    try {
      // Parallel initialization for maximum speed
      final startTime = DateTime.now();

      // Start onboarding check immediately (cache result)
      final onboardingFuture = OnboardingService.isOnboardingCompleted();

      // Initialize critical services in parallel
      _updateProgress(0.2, 'Initializing services...');
      final servicesFuture = Future.wait([
        TimeBankManager.initialize(),
        NotificationService.initialize(),
      ]);

      // Check for cached onboarding status simultaneously
      final onboardingCompleted = await onboardingFuture;
      _updateProgress(0.4, 'Checking setup status...');

      // Wait for service initialization while continuing progress
      await servicesFuture;
      _updateProgress(0.7, 'Finalizing setup...');

      final initializationTime = DateTime.now().difference(startTime);
      print('[Splash] Total initialization time: ${initializationTime.inMilliseconds}ms');

      if (onboardingCompleted) {
        // Pre-start monitoring in background while showing smooth transition
        if (!mounted) return;
        _updateProgress(0.9, 'Starting app monitor...');

        // Start monitoring asynchronously - don't block UI
        unawaited(AppUsageMonitor.start().catchError((e) {
          print('[Splash] Monitoring initialization failed: $e');
          // Non-critical, don't block startup
        }));

        _updateProgress(1.0, 'Welcome back!');
        await Future.delayed(const Duration(milliseconds: 200)); // Brighter animation
        if (!mounted) return;

        Navigator.of(context).pushReplacementNamed('/dashboard');
      } else {
        _updateProgress(1.0, 'Starting first-time setup...');
        await Future.delayed(const Duration(milliseconds: 200));
        if (!mounted) return;

        Navigator.of(context).pushReplacementNamed('/onboarding');
      }
    } catch (e) {
      print('[Splash] Critical initialization error: $e');
      _updateProgress(0.0, 'Error loading app. Retrying...');
      await Future.delayed(const Duration(seconds: 1)); // Faster retry
      if (mounted) _bootstrap();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: GradientBackground(
        overlay: _SplashBackdrop(),
        child: SafeArea(
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // App logo/icon with subtle animation
                  Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        colors: [AppTheme.primaryAccent, Color(0xFF7C3AED)],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.primaryAccent.withOpacity(0.3),
                          blurRadius: 30,
                          spreadRadius: 5,
                        ),
                      ],
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Image.asset(
                        'assets/images/RepScroll_logo.png',
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'RepScroll',
                    style: AppTheme.heading2.copyWith(
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Earn Your Scroll Time',
                    style: AppTheme.bodySmall.copyWith(
                      color: AppTheme.textGray400,
                    ),
                  ),
                  const SizedBox(height: 48),
                  // Progress indicator
                  Container(
                    width: 200,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(2),
                    ),
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: _progress,
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AppTheme.primaryAccent, Color(0xFF7C3AED)],
                          ),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _status,
                    style: AppTheme.bodySmall.copyWith(
                      color: Colors.white,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SplashBackdrop extends StatefulWidget {
  @override
  State<_SplashBackdrop> createState() => _SplashBackdropState();
}

class _SplashBackdropState extends State<_SplashBackdrop>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(seconds: 8),
      vsync: this,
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
              top: -100 + 50 * _controller.value,
              left: -80,
              child: Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF6A4CFF).withOpacity(0.15),
                ),
              ),
            ),
            Positioned(
              bottom: -120 + 60 * (1 - _controller.value),
              right: -100,
              child: Container(
                width: 180,
                height: 180,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF00C2FF).withOpacity(0.12),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
