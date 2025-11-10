import 'package:flutter/material.dart';
import 'dart:math' as math;
import '../theme/app_theme.dart';

class CircularProgressRing extends StatelessWidget {
  final int currentMinutes;
  final int totalMinutes;
  final double size;

  const CircularProgressRing({
    super.key,
    required this.currentMinutes,
    required this.totalMinutes,
    this.size = 200,
  });

  @override
  Widget build(BuildContext context) {
    final progress = totalMinutes > 0 ? (currentMinutes / totalMinutes).clamp(0.0, 1.0) : 0.0;
    final circumference = 2 * math.pi * 85; // radius = 85
    final strokeDasharray = circumference;
    final strokeDashoffset = circumference * (1 - progress);

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Background ring
          CustomPaint(
            size: Size(size, size),
            painter: _RingPainter(
              strokeWidth: 16,
              color: AppTheme.cardBackground,
              progress: 1.0,
            ),
          ),
          // Progress ring
          CustomPaint(
            size: Size(size, size),
            painter: _RingPainter(
              strokeWidth: 16,
              color: AppTheme.primaryAccent,
              progress: progress,
              strokeDasharray: strokeDasharray,
              strokeDashoffset: strokeDashoffset,
              gradient: AppTheme.progressGradient,
            ),
          ),
          // Center text
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                currentMinutes.toString(),
                style: AppTheme.heading1.copyWith(
                  fontSize: 48,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'minutes',
                style: AppTheme.bodyMedium.copyWith(
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double strokeWidth;
  final Color color;
  final double progress;
  final double? strokeDasharray;
  final double? strokeDashoffset;
  final Gradient? gradient;

  _RingPainter({
    required this.strokeWidth,
    required this.color,
    required this.progress,
    this.strokeDasharray,
    this.strokeDashoffset,
    this.gradient,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = 85.0;

    final paint = Paint()
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    if (gradient != null) {
      paint.shader = gradient!.createShader(
        Rect.fromCircle(center: center, radius: radius),
      );
    } else {
      paint.color = color;
    }

    if (strokeDasharray != null && strokeDashoffset != null) {
      // Draw dashed progress ring
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2, // Start from top
        math.pi * 2 * progress,
        false,
        paint,
      );
    } else {
      // Draw full background ring
      canvas.drawCircle(center, radius, paint);
    }

    // Add glow effect for progress ring
    if (gradient != null && progress > 0) {
      final glowPaint = Paint()
        ..strokeWidth = strokeWidth
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10)
        ..shader = gradient!.createShader(
          Rect.fromCircle(center: center, radius: radius),
        );

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        math.pi * 2 * progress,
        false,
        glowPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.color != color ||
        oldDelegate.strokeDasharray != strokeDasharray ||
        oldDelegate.strokeDashoffset != strokeDashoffset;
  }
}

