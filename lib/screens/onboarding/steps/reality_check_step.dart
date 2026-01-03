import 'package:flutter/material.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/design_system/neon_button.dart';

class RealityCheckStep extends StatefulWidget {
  final VoidCallback onNext;
  final Function(int) onUsageChanged;

  const RealityCheckStep({
    super.key,
    required this.onNext,
    required this.onUsageChanged,
  });

  @override
  State<RealityCheckStep> createState() => _RealityCheckStepState();
}

class _RealityCheckStepState extends State<RealityCheckStep> {
  double _currentUsage = 5;

  @override
  Widget build(BuildContext context) {
    final daysPerYear = (_currentUsage * 365 / 24).round();

    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 48),
          Text(
            'Reality Check',
            style: AppTheme.headlineLarge,
          ),
          const SizedBox(height: 8),
          Text(
            'How many hours do you spend on your phone daily?',
            style: AppTheme.bodyLarge,
          ),
          
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      _currentUsage.round().toString(),
                      style: AppTheme.displayLarge.copyWith(fontSize: 64),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'hrs',
                      style: AppTheme.headlineMedium.copyWith(
                        color: AppTheme.textDim,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 32),
                
                SliderTheme(
                  data: SliderThemeData(
                    activeTrackColor: AppTheme.primary,
                    inactiveTrackColor: AppTheme.surfaceHighlight,
                    thumbColor: AppTheme.primary,
                    overlayColor: AppTheme.primary.withOpacity(0.2),
                    trackHeight: 8,
                    thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 12),
                  ),
                  child: Slider(
                    value: _currentUsage,
                    min: 1,
                    max: 12,
                    divisions: 11,
                    onChanged: (value) {
                      setState(() {
                        _currentUsage = value;
                      });
                      widget.onUsageChanged(value.round());
                    },
                  ),
                ),
                
                const SizedBox(height: 32),
                RichText(
                  textAlign: TextAlign.center,
                  text: TextSpan(
                    style: AppTheme.bodyMedium,
                    children: [
                      const TextSpan(text: "That's roughly "),
                      TextSpan(
                        text: '$daysPerYear days',
                        style: AppTheme.bodyMedium.copyWith(
                          color: AppTheme.error,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const TextSpan(text: ' of your life every year.'),
                    ],
                  ),
                ),
              ],
            ),
          ),
          
          NeonButton(
            text: 'Continue',
            onPressed: widget.onNext,
            fullWidth: true,
          ),
        ],
      ),
    );
  }
}
