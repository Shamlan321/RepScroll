import 'package:flutter/material.dart';

class GradientBackground extends StatelessWidget {
  final Widget child;
  final Alignment gradientBegin;
  final Alignment gradientEnd;
  final List<Color> colors;
  final Widget? overlay;

  const GradientBackground({
    super.key,
    required this.child,
    this.gradientBegin = Alignment.topCenter,
    this.gradientEnd = Alignment.bottomCenter,
    this.colors = const [
      Color(0xFF000000), // Pitch black
      Color(0xFF000000), // Pitch black
      Color(0xFF1A0033), // Deep purple
    ],
    this.overlay,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: gradientBegin,
          end: gradientEnd,
          colors: colors,
        ),
      ),
      child: Stack(
        children: [
          if (overlay != null) Positioned.fill(child: overlay!),
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withOpacity(0.6),
                    Colors.transparent,
                    Colors.black.withOpacity(0.4),
                  ],
                  stops: const [0.0, 0.45, 1.0],
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}


