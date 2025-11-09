import 'package:flutter/material.dart';
import '../../services/time_bank_manager.dart';
import '../../theme/app_theme.dart';

class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key});

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  bool _loading = true;
  double _dailyLimit = 30.0;
  double _exchangeRate = 2.0; // minutes per pushup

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
    setState(() {
      _loading = true;
    });
    await TimeBankManager.setDailyLimitMinutes(_dailyLimit.round());
    await TimeBankManager.setPushupMinutesPerRep(_exchangeRate);
    await TimeBankManager.resetToDailyLimit();
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed('/dashboard');
  }

  void _decreaseExchangeRate() {
    if (_exchangeRate > 0.5) {
      setState(() {
        _exchangeRate -= 0.5;
      });
    }
  }

  void _increaseExchangeRate() {
    if (_exchangeRate < 10.0) {
      setState(() {
        _exchangeRate += 0.5;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.primaryBackground,
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.spacing6,
                  vertical: AppTheme.spacing16,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header
                    Text(
                      'Set Your Daily Limit',
                      style: AppTheme.heading3,
                    ),
                    const SizedBox(height: AppTheme.spacing12),
                    // Time Display
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // Large Number Display
                          Text(
                            _dailyLimit.round().toString(),
                            style: AppTheme.heading1.copyWith(
                              fontSize: 96,
                              color: AppTheme.primaryAccent,
                            ),
                          ),
                          const SizedBox(height: AppTheme.spacing8),
                          Text(
                            'minutes',
                            style: AppTheme.bodyLarge.copyWith(
                              fontSize: 24,
                            ),
                          ),
                          const SizedBox(height: AppTheme.spacing12),
                          // Slider
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: AppTheme.spacing4),
                            child: Column(
                              children: [
                                Slider(
                                  value: _dailyLimit,
                                  min: 0,
                                  max: 180,
                                  divisions: 36, // 5-minute steps
                                  label: '${_dailyLimit.round()} minutes',
                                  activeColor: AppTheme.primaryAccent,
                                  inactiveColor: AppTheme.cardBackground,
                                  onChanged: (value) {
                                    setState(() {
                                      _dailyLimit = value;
                                    });
                                  },
                                ),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      '0',
                                      style: AppTheme.labelSmall,
                                    ),
                                    Text(
                                      '180 mins',
                                      style: AppTheme.labelSmall,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppTheme.spacing16),
                          // Exchange Rate Card
                          Container(
                            width: double.infinity,
                            decoration: AppTheme.cardDecoration,
                            padding: const EdgeInsets.all(AppTheme.spacing6),
                            child: Column(
                              children: [
                                Text(
                                  'Exchange Rate',
                                  style: AppTheme.bodyMedium.copyWith(
                                    color: AppTheme.textGray400,
                                  ),
                                ),
                                const SizedBox(height: AppTheme.spacing3),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    // Minus Button
                                    IconButton(
                                      onPressed: _decreaseExchangeRate,
                                      icon: const Icon(Icons.remove),
                                      style: IconButton.styleFrom(
                                        backgroundColor: AppTheme.secondaryBackground,
                                        foregroundColor: AppTheme.textWhite,
                                        shape: const CircleBorder(),
                                        padding: const EdgeInsets.all(10),
                                      ),
                                    ),
                                    const SizedBox(width: AppTheme.spacing4),
                                    // Exchange Rate Display
                                    SizedBox(
                                      width: 200,
                                      child: Text(
                                        '1 pushup = ${_exchangeRate.toStringAsFixed(1)} minutes',
                                        textAlign: TextAlign.center,
                                        style: AppTheme.bodyMedium.copyWith(
                                          color: AppTheme.textWhite,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: AppTheme.spacing4),
                                    // Plus Button
                                    IconButton(
                                      onPressed: _increaseExchangeRate,
                                      icon: const Icon(Icons.add),
                                      style: IconButton.styleFrom(
                                        backgroundColor: AppTheme.secondaryBackground,
                                        foregroundColor: AppTheme.textWhite,
                                        shape: const CircleBorder(),
                                        padding: const EdgeInsets.all(10),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Start Button
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: _saveAndContinue,
                        style: AppTheme.primaryButtonStyleLarge,
                        child: Text(
                          'Start Using RepScroll',
                          style: AppTheme.labelLarge,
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
