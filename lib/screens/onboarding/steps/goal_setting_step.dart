import 'package:flutter/material.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/design_system/neon_button.dart';

class GoalSettingStep extends StatefulWidget {
  final VoidCallback onNext;
  final int currentUsage;
  final Function(int) onGoalChanged;

  const GoalSettingStep({
    super.key,
    required this.onNext,
    required this.currentUsage,
    required this.onGoalChanged,
  });

  @override
  State<GoalSettingStep> createState() => _GoalSettingStepState();
}

class _GoalSettingStepState extends State<GoalSettingStep> {
  late double _targetUsage;

  @override
  void initState() {
    super.initState();
    _targetUsage = 2.0; // Default goal
  }

  @override
  Widget build(BuildContext context) {
    final savedHours = widget.currentUsage - _targetUsage.round();

    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 48),
          Text(
            'Set Your Goal',
            style: AppTheme.headlineLarge,
          ),
          const SizedBox(height: 8),
          Text(
            'How much time do you *want* to spend?',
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
                      _targetUsage.round().toString(),
                      style: AppTheme.displayLarge.copyWith(
                        fontSize: 64,
                        color: AppTheme.primary,
                        shadows: [
                          Shadow(
                            color: AppTheme.primary.withOpacity(0.5),
                            blurRadius: 20,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'hrs',
                      style: AppTheme.headlineMedium.copyWith(
                        color: AppTheme.primary.withOpacity(0.5),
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
                    value: _targetUsage,
                    min: 0,
                    max: widget.currentUsage.toDouble(),
                    divisions: widget.currentUsage > 0 ? widget.currentUsage : 1,
                    onChanged: (value) {
                      setState(() {
                        _targetUsage = value;
                      });
                      widget.onGoalChanged(value.round());
                    },
                  ),
                ),
                
                const SizedBox(height: 32),
                if (savedHours > 0)
                  RichText(
                    textAlign: TextAlign.center,
                    text: TextSpan(
                      style: AppTheme.bodyMedium,
                      children: [
                        const TextSpan(text: "You'll save "),
                        TextSpan(
                          text: '$savedHours hours',
                          style: AppTheme.bodyMedium.copyWith(
                            color: AppTheme.success,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const TextSpan(text: ' daily for real life.'),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          
          NeonButton(
            text: 'Set Goal',
            onPressed: widget.onNext,
            fullWidth: true,
          ),
        ],
      ),
    );
  }
}
