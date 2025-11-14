import 'package:flutter/material.dart';

import '../models/stats_models.dart';
import '../theme/app_theme.dart';

class WeeklyBarChart extends StatelessWidget {
  final List<DailyStats> stats;
  final double height;
  final double barWidth;
  final EdgeInsetsGeometry padding;

  const WeeklyBarChart({
    super.key,
    required this.stats,
    this.height = 180,
    this.barWidth = 14,
    this.padding = const EdgeInsets.symmetric(horizontal: 8),
  });

  @override
  Widget build(BuildContext context) {
    if (stats.isEmpty) {
      return const SizedBox.shrink();
    }

    final maxPushups =
        stats.fold<int>(0, (max, stat) => stat.pushups > max ? stat.pushups : max);
    final weekdayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    return SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: stats.map((stat) {
          final ratio =
              maxPushups == 0 ? 0.05 : (stat.pushups / maxPushups).clamp(0.05, 1.0);
          final weekday = weekdayLabels[stat.date.weekday - 1];
          return Expanded(
            child: Padding(
              padding: padding,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: Container(
                        width: barWidth,
                        height: (height - 48) * ratio,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          gradient: const LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: [
                              Color(0xFF6A4CFF),
                              Color(0xFF9F7BFF),
                            ],
                          ),
                        ),
                        child: Tooltip(
                          message:
                              '${stat.pushups} pushups · ${stat.timeEarnedMinutes} min',
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.75),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          textStyle: AppTheme.bodySmall.copyWith(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                          verticalOffset: -12,
                          child: const SizedBox.expand(),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    weekday,
                    style: AppTheme.labelSmall.copyWith(
                      color: AppTheme.textGray500,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

