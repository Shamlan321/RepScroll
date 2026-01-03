import 'package:flutter/material.dart';

/// Custom page route with premium Zoom + Fade transition
/// Duration: 300ms (standard Material motion duration)
/// Curve: easeOutQuart (Snappy start, smooth deceleration)
class SmoothPageRoute extends PageRouteBuilder {
  final Widget page;

  SmoothPageRoute({required this.page})
      : super(
          pageBuilder: (context, animation, secondaryAnimation) => page,
          transitionDuration: const Duration(milliseconds: 300),
          reverseTransitionDuration: const Duration(milliseconds: 200), // Faster exit for snappy feel
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            // Optimized curve for expanding content
            final curvedAnimation = CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutQuart,
              reverseCurve: Curves.easeOutQuart,
            );

            // Zoom in slightly (0.95 -> 1.0)
            // This creates a feeling of depth without being overwhelming
            final scaleAnimation = Tween<double>(
              begin: 0.95,
              end: 1.0,
            ).animate(curvedAnimation);

            // Fade in for seamless appearance
            final fadeAnimation = Tween<double>(
              begin: 0.0,
              end: 1.0,
            ).animate(curvedAnimation);

            return ScaleTransition(
              scale: scaleAnimation,
              child: FadeTransition(
                opacity: fadeAnimation,
                child: child,
              ),
            );
          },
        );
}
