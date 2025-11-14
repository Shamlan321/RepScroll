import 'dart:ui';

import 'package:flutter/material.dart';

import '../../services/time_bank_manager.dart';
import '../../theme/app_theme.dart';
import '../../widgets/gradient_background.dart';

class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key});

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  bool _loading = true;
  double _dailyLimit = 60;
  double _exchangeRate = 3.0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final minutes = await TimeBankManager.getDailyLimitMinutes();
    final pushupMinutesPerRep = await TimeBankManager.getPushupMinutesPerRep();
    if (!mounted) return;
    setState(() {
      _dailyLimit = minutes.toDouble();
      _exchangeRate = pushupMinutesPerRep;
      _loading = false;
    });
  }

  Future<void> _saveAndContinue() async {
    setState(() => _loading = true);
    await TimeBankManager.setDailyLimitMinutes(_dailyLimit.round());
    await TimeBankManager.setPushupMinutesPerRep(_exchangeRate);
    await TimeBankManager.resetToDailyLimit();
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed('/dashboard');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: GradientBackground(
        overlay: const _AnimatedSetupBackdrop(),
        child: SafeArea(
          child: _loading
              ? const Center(
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation(AppTheme.primaryAccent),
                  ),
                )
              : Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
                  child: Column(
                    children: [
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: _saveAndContinue,
                          child: Text(
                            'Skip',
                            style: AppTheme.bodySmall.copyWith(
                              color: AppTheme.textGray500,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      const _ProgressDots(currentStep: 3, totalSteps: 3),
                      const SizedBox(height: 32),
                      Text(
                        'Pick your time bank',
                        style: AppTheme.heading2.copyWith(fontSize: 30),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Choose your daily screen-time goal and how many minutes each pushup earns.',
                        style: AppTheme.bodySmall.copyWith(color: AppTheme.textGray500),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 32),
                      _RatioSelector(
                        exchangeRate: _exchangeRate,
                        onSelected: (minutes) => setState(() => _exchangeRate = minutes),
                      ),
                      const SizedBox(height: 24),
                      _DailyLimitSelector(
                        dailyLimit: _dailyLimit,
                        onChanged: (value) => setState(() => _dailyLimit = value),
                      ),
                      const Spacer(),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _saveAndContinue,
                          style: AppTheme.primaryButtonStyleLarge.copyWith(
                            backgroundColor: const MaterialStatePropertyAll(Color(0xFF6A4CFF)),
                            foregroundColor: const MaterialStatePropertyAll(Colors.white),
                          ),
                          child: const Text('Start RepScroll'),
                        ),
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}

class _RatioSelector extends StatelessWidget {
  final double exchangeRate;
  final ValueChanged<double> onSelected;

  const _RatioSelector({required this.exchangeRate, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    final options = [
      _RatioOption(minutes: 15),
      _RatioOption(minutes: 30),
      _RatioOption(minutes: 45),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Pushup to time ratio',
          style: AppTheme.heading4,
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth > 420;
            final cards = options.map((option) {
              final selected = (exchangeRate - option.minutes).abs() < 0.1;
              return Expanded(
                child: InkWell(
                  onTap: () => onSelected(option.minutes),
                  borderRadius: BorderRadius.circular(AppTheme.radius3xl),
                  child: Ink(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(AppTheme.radius3xl),
                      gradient: selected
                          ? const LinearGradient(
                              colors: [Color(0xFF6A4CFF), Color(0xFF8B5DFF)],
                            )
                          : null,
                      color: selected ? null : Colors.white.withOpacity(0.04),
                      border: Border.all(
                        color: selected
                            ? Colors.transparent
                            : Colors.white.withOpacity(0.08),
                      ),
                    ),
                    child: Column(
                      children: [
                        const Text(
                          '10 pushups',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Icon(Icons.swap_horiz, color: Colors.white70),
                        const SizedBox(height: 12),
                        Text(
                          '${option.minutes.toInt()} minutes',
                          style: AppTheme.bodySmall.copyWith(color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList();

            if (isWide) {
              final rowChildren = <Widget>[];
              for (var i = 0; i < cards.length; i++) {
                rowChildren.add(cards[i]);
                if (i != cards.length - 1) {
                  rowChildren.add(const SizedBox(width: 12));
                }
              }
              return Row(children: rowChildren);
            }

            final columnChildren = <Widget>[];
            for (var i = 0; i < cards.length; i++) {
              columnChildren.add(cards[i]);
              if (i != cards.length - 1) {
                columnChildren.add(const SizedBox(height: 12));
              }
            }
            return Column(children: columnChildren);
          },
        ),
      ],
    );
  }
}

class _DailyLimitSelector extends StatelessWidget {
  final double dailyLimit;
  final ValueChanged<double> onChanged;

  const _DailyLimitSelector({required this.dailyLimit, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTheme.radius3xl),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
        color: Colors.white.withOpacity(0.04),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Daily time bank',
            style: AppTheme.heading4,
          ),
          const SizedBox(height: 12),
          Text(
            '${dailyLimit.round()} minutes',
            style: AppTheme.heading2.copyWith(fontSize: 36),
          ),
          Slider(
            value: dailyLimit.clamp(15, 240),
            min: 15,
            max: 240,
            divisions: 15,
            label: '${dailyLimit.round()} min',
            onChanged: onChanged,
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('15 min', style: AppTheme.labelSmall.copyWith(color: AppTheme.textGray500)),
              Text('4 hours', style: AppTheme.labelSmall.copyWith(color: AppTheme.textGray500)),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProgressDots extends StatelessWidget {
  final int currentStep;
  final int totalSteps;

  const _ProgressDots({required this.currentStep, required this.totalSteps});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(totalSteps, (index) {
        final active = index + 1 == currentStep;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          margin: const EdgeInsets.symmetric(horizontal: 6),
          width: active ? 24 : 8,
          height: 8,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: active ? AppTheme.primaryAccent : Colors.white.withOpacity(0.2),
          ),
        );
      }),
    );
  }
}

class _RatioOption {
  final double minutes;

  _RatioOption({required this.minutes});
}

class _AnimatedSetupBackdrop extends StatefulWidget {
  const _AnimatedSetupBackdrop();

  @override
  State<_AnimatedSetupBackdrop> createState() => _AnimatedSetupBackdropState();
}

class _AnimatedSetupBackdropState extends State<_AnimatedSetupBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 22),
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
              top: -160 + 90 * _controller.value,
              left: -150,
              child: _blurBlob(const Color(0xFF6A4CFF), 340),
            ),
            Positioned(
              bottom: -200 + 90 * (1 - _controller.value),
              right: -150,
              child: _blurBlob(const Color(0xFF00B4D8), 320),
            ),
          ],
        );
      },
    );
  }

  Widget _blurBlob(Color color, double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withOpacity(0.22),
      ),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 120, sigmaY: 120),
        child: const SizedBox.expand(),
      ),
    );
  }
}
