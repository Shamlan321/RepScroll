import 'package:flutter/material.dart';
import '../../services/time_bank_manager.dart';

class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key});

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  bool _loading = true;
  int _dailyLimit = 30;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final minutes = await TimeBankManager.getDailyLimitMinutes();
    if (!mounted) return;
    setState(() {
      _dailyLimit = minutes;
      _loading = false;
    });
  }

  Future<void> _saveAndContinue() async {
    setState(() {
      _loading = true;
    });
    await TimeBankManager.setDailyLimitMinutes(_dailyLimit);
    await TimeBankManager.resetToDailyLimit();
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed('/dashboard');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Daily Limit'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Set how much Instagram time you allow per day.',
                    style: theme.textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Text(
                        'Daily limit',
                        style: theme.textTheme.titleMedium,
                      ),
                      const Spacer(),
                      Text(
                        '$_dailyLimit min',
                        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                  Slider(
                    value: _dailyLimit.toDouble(),
                    min: 5,
                    max: 180,
                    divisions: (180 - 5),
                    label: '$_dailyLimit min',
                    onChanged: (v) {
                      setState(() {
                        _dailyLimit = v.round();
                      });
                    },
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final v in [15, 30, 45, 60, 90, 120])
                        ChoiceChip(
                          label: Text('$v min'),
                          selected: _dailyLimit == v,
                          onSelected: (_) {
                            setState(() {
                              _dailyLimit = v;
                            });
                          },
                        ),
                    ],
                  ),
                  const Spacer(),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: _saveAndContinue,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2196F3),
                        foregroundColor: Colors.white,
                        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                      child: const Text('Save and Continue'),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}