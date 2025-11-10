import 'package:flutter/material.dart';
import '../services/stats_service.dart';
import '../theme/app_theme.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  List<int> _weeklyPushups = List.filled(7, 0);
  int _totalPushups = 0;
  int _timeEarned = 0;
  int _activeDays = 0;
  int _dailyAverage = 0;
  int _streak = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    final weekly = await StatsService.getWeeklyPushups();
    final total = await StatsService.getWeeklyTotalPushups();
    final timeEarned = await StatsService.getTodayTimeEarned(); // For now, just today's
    final activeDays = await StatsService.getActiveDays();
    final average = await StatsService.getDailyAverage();
    final streak = await StatsService.getStreak();

    if (!mounted) return;
    setState(() {
      _weeklyPushups = weekly;
      _totalPushups = total;
      _timeEarned = timeEarned; // TODO: Calculate total time earned for week
      _activeDays = activeDays;
      _dailyAverage = average;
      _streak = streak;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        backgroundColor: AppTheme.primaryBackground,
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.primaryBackground,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.spacing6,
            vertical: AppTheme.spacing12,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back, color: AppTheme.textWhite),
                  ),
                  Text(
                    'Your Progress',
                    style: AppTheme.heading3,
                  ),
                ],
              ),
              const SizedBox(height: AppTheme.spacing8),
              // Chart
              Container(
                height: 200,
                padding: const EdgeInsets.all(20),
                decoration: AppTheme.cardDecoration,
                child: Stack(
                  children: [
                    // Bars
                    Align(
                      alignment: Alignment.bottomCenter,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 30),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: List.generate(
                            _weeklyPushups.length,
                            (index) => Expanded(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  // Value label on top
                                  if (_weeklyPushups[index] > 0)
                                    Text(
                                      _weeklyPushups[index].toString(),
                                      style: AppTheme.labelSmall.copyWith(
                                        color: AppTheme.textWhite,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  const SizedBox(height: 4),
                                  // Bar
                                  Container(
                                    width: 20,
                                    height: 120 *
                                        (_weeklyPushups[index] /
                                                (_weeklyPushups.isEmpty
                                                    ? 20.0
                                                    : (_weeklyPushups.reduce((a, b) => a > b ? a : b) * 1.2)))
                                        .clamp(0.0, 1.0),
                                    decoration: BoxDecoration(
                                      color: AppTheme.primaryAccent,
                                      borderRadius: const BorderRadius.vertical(
                                        top: Radius.circular(8),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    // Day labels at bottom
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          Expanded(
                            child: Center(
                              child: Text(
                                'Mon',
                                style: AppTheme.labelSmall.copyWith(
                                  color: AppTheme.textGray500,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: Center(
                              child: Text(
                                'Tue',
                                style: AppTheme.labelSmall.copyWith(
                                  color: AppTheme.textGray500,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: Center(
                              child: Text(
                                'Wed',
                                style: AppTheme.labelSmall.copyWith(
                                  color: AppTheme.textGray500,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: Center(
                              child: Text(
                                'Thu',
                                style: AppTheme.labelSmall.copyWith(
                                  color: AppTheme.textGray500,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: Center(
                              child: Text(
                                'Fri',
                                style: AppTheme.labelSmall.copyWith(
                                  color: AppTheme.textGray500,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: Center(
                              child: Text(
                                'Sat',
                                style: AppTheme.labelSmall.copyWith(
                                  color: AppTheme.textGray500,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: Center(
                              child: Text(
                                'Sun',
                                style: AppTheme.labelSmall.copyWith(
                                  color: AppTheme.textGray500,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppTheme.spacing6),
              // Summary Cards
              Row(
                children: [
                  Expanded(
                    child: _SummaryCard(
                      label: 'Total Pushups',
                      value: _totalPushups.toString(),
                      color: AppTheme.textWhite,
                    ),
                  ),
                  const SizedBox(width: AppTheme.spacing4),
                  Expanded(
                    child: _SummaryCard(
                      label: 'Time Earned',
                      value: '${_timeEarned}m',
                      color: AppTheme.successGreen,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTheme.spacing4),
              Row(
                children: [
                  Expanded(
                    child: _SummaryCard(
                      label: 'Active Days',
                      value: _activeDays.toString(),
                      color: AppTheme.textWhite,
                    ),
                  ),
                  const SizedBox(width: AppTheme.spacing4),
                  Expanded(
                    child: _SummaryCard(
                      label: 'Daily Average',
                      value: _dailyAverage.toString(),
                      color: AppTheme.textWhite,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTheme.spacing8),
              // Streak Badge
              Container(
                padding: const EdgeInsets.all(AppTheme.spacing6),
                decoration: BoxDecoration(
                  gradient: AppTheme.streakGradient,
                  borderRadius: BorderRadius.circular(AppTheme.radius2xl),
                  boxShadow: AppTheme.cardShadow,
                ),
                child: Column(
                  children: [
                    const Text(
                      '🔥',
                      style: TextStyle(fontSize: 48),
                    ),
                    const SizedBox(height: AppTheme.spacing2),
                    Text(
                      '$_streak Day Streak!',
                      style: AppTheme.heading4.copyWith(
                        fontSize: 24,
                        color: AppTheme.textWhite,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _SummaryCard({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: AppTheme.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTheme.labelSmall,
          ),
          const SizedBox(height: AppTheme.spacing2),
          Text(
            value,
            style: AppTheme.heading4.copyWith(
              fontSize: 36,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

