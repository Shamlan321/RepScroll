import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class SimpleBarChart extends StatelessWidget {
  final List<int> data;
  final double maxValue;
  final Color barColor;
  final List<String> labels;

  const SimpleBarChart({
    super.key,
    required this.data,
    this.maxValue = 20.0,
    this.barColor = AppTheme.primaryAccent,
    required this.labels,
  });

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) {
      return const SizedBox.shrink();
    }

    final effectiveMax = maxValue > 0
        ? maxValue
        : (data.reduce((a, b) => a > b ? a : b) * 1.2).toDouble();

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: List.generate(
        data.length,
        (index) => Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Bar
              Container(
                width: 20,
                height: 150 * (data[index] / effectiveMax).clamp(0.0, 1.0),
                decoration: BoxDecoration(
                  color: barColor,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(8),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              // Label
              Text(
                labels[index],
                style: AppTheme.labelSmall.copyWith(
                  color: AppTheme.textGray500,
                  fontSize: 12,
                ),
              ),
              // Value label on top of bar
              if (data[index] > 0)
                Positioned(
                  top: 0,
                  child: Text(
                    data[index].toString(),
                    style: AppTheme.labelSmall.copyWith(
                      color: AppTheme.textWhite,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

