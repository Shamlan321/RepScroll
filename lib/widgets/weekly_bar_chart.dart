import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

import '../models/stats_models.dart';
import '../theme/app_theme.dart';
import '../utils/date_helpers.dart';

class WeeklyBarChart extends StatelessWidget {
  final List<DailyStats> stats;
  final double height;
  final double barWidth;
  final bool isLoading;

  const WeeklyBarChart({
    super.key,
    required this.stats,
    this.height = 220,
    this.barWidth = 16,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return SizedBox(
        height: height,
        child: const Center(child: CircularProgressIndicator()),
      );
    }

    if (stats.isEmpty) {
      return SizedBox(
        height: height,
        child: Center(
          child: Text(
            'No activity yet',
            style: AppTheme.bodyMedium.copyWith(color: AppTheme.textDim),
          ),
        ),
      );
    }

    // Process data to ensure we have 7 days (fill gaps if needed, or just use what's passed)
    // Assuming 'stats' is already the last 7 days from the service.

    // Find max Y for scaling with some padding
    double maxY = 0;
    for (var s in stats) {
      if (s.pushups > maxY) maxY = s.pushups.toDouble();
    }
    if (maxY == 0) maxY = 10;
    maxY *= 1.2; // Add 20% breathing room

    return SizedBox(
      height: height,
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: maxY,
          barTouchData: BarTouchData(
            enabled: true,
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (group) => AppTheme.surfaceHighlight,
              tooltipPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              tooltipMargin: 8,
              tooltipRoundedRadius: 8,
              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                final stat = stats[group.x];
                return BarTooltipItem(
                  '${stat.pushups} Reps\n',
                  AppTheme.labelLarge.copyWith(color: AppTheme.accent),
                  children: [
                    TextSpan(
                      text: '${stat.timeEarnedMinutes} min',
                      style: AppTheme.bodySmall.copyWith(color: AppTheme.textSecondary),
                    ),
                  ],
                );
              },
            ),
          ),
          titlesData: FlTitlesData(
            show: true,
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 30, // Prevent clipping
                getTitlesWidget: (value, meta) {
                  final index = value.toInt();
                  if (index >= 0 && index < stats.length) {
                    // Use shortened day name
                    final days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
                    // Or map actual date:
                    final date = stats[index].date;
                    final dayName = days[date.weekday - 1]; // 1=Mon
                    
                    final isToday = DateHelpers.isToday(date);
                    
                    return SideTitleWidget(
                      axisSide: meta.axisSide,
                      space: 8,
                      child: Text(
                        dayName,
                        style: isToday 
                            ? AppTheme.labelLarge.copyWith(color: AppTheme.accent)
                            : AppTheme.bodySmall.copyWith(color: AppTheme.textDim),
                      ),
                    );
                  }
                  return const SizedBox();
                },
              ),
            ),
            leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: maxY / 4,
            getDrawingHorizontalLine: (value) => FlLine(
              color: AppTheme.surfaceHighlight.withOpacity(0.5),
              strokeWidth: 1,
              dashArray: [5, 5],
            ),
          ),
          borderData: FlBorderData(show: false),
          barGroups: List.generate(stats.length, (index) {
            final stat = stats[index];
            final isToday = DateHelpers.isToday(stat.date);
            
            return BarChartGroupData(
              x: index,
              barRods: [
                BarChartRodData(
                  toY: stat.pushups.toDouble(),
                  gradient: LinearGradient(
                    colors: isToday
                        ? [const Color(0xFF6366F1), const Color(0xFFA855F7)] // Indigo to Purple
                        : [AppTheme.surfaceHighlight, AppTheme.surfaceHighlight.withOpacity(0.8)],
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                  ),
                  width: barWidth,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                  backDrawRodData: BackgroundBarChartRodData(
                    show: true,
                    toY: maxY, // Full height background for "track" effect
                    color: AppTheme.surface.withOpacity(0.3),
                  ),
                ),
              ],
            );
          }),
        ),
        swapAnimationDuration: const Duration(milliseconds: 400),
        swapAnimationCurve: Curves.easeOutCubic,
      ),
    );
  }
}

