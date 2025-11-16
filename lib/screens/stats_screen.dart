import 'dart:ui';

import 'package:flutter/material.dart';

import '../models/stats_models.dart';
import '../services/stats_service.dart';
import '../theme/app_theme.dart';
import '../utils/date_helpers.dart';
import '../widgets/gradient_background.dart';
import '../widgets/weekly_bar_chart.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  bool _loading = true;
  List<DailyStats> _weeklyStats = const [];
  List<DailyStats> _recentStats = const [];
  int _todayPushups = 0;
  int _todayTimeEarned = 0;
  int _currentStreak = 0;
  LifetimeStats? _lifetimeStats;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    try {
      setState(() => _loading = true);
      await StatsService.ensureDailyStatsUpToDate();
      final weeklyFuture = StatsService.getDailyStats(days: 7);
      final recentFuture = StatsService.getDailyStats(days: 14);
      final pushupsFuture = StatsService.getTodayPushups();
      final earnedFuture = StatsService.getTodayTimeEarned();
      final streakFuture = StatsService.getCurrentStreak();
      final lifetimeFuture = StatsService.getLifetimeStats();

      final results = await Future.wait([
        weeklyFuture,
        recentFuture,
        pushupsFuture,
        earnedFuture,
        streakFuture,
        lifetimeFuture,
      ]);

      if (!mounted) return;
      setState(() {
        _weeklyStats = results[0] as List<DailyStats>;
        _recentStats = results[1] as List<DailyStats>;
        _todayPushups = results[2] as int;
        _todayTimeEarned = results[3] as int;
        _currentStreak = results[4] as int;
        _lifetimeStats = results[5] as LifetimeStats;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      // ignore: avoid_print
      print('[StatsScreen] Error loading stats: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: GradientBackground(
        overlay: _AnimatedStatsBackdrop(),
        child: SafeArea(
          child: RefreshIndicator(
            onRefresh: _loadStats,
            color: AppTheme.primaryAccent,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final horizontalPadding = constraints.maxWidth > 600 ? 32.0 : 16.0;
                return CustomScrollView(
                  physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  slivers: [
                    SliverPadding(
                      padding: EdgeInsets.symmetric(
                        horizontal: horizontalPadding,
                        vertical: 24,
                      ),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate(
                          [
                            _buildHeader(context),
                            const SizedBox(height: 24),
                            if (_loading)
                              const Center(
                                child: Padding(
                                  padding: EdgeInsets.symmetric(vertical: 64),
                                  child: CircularProgressIndicator(
                                    valueColor: AlwaysStoppedAnimation(
                                      AppTheme.primaryAccent,
                                    ),
                                  ),
                                ),
                              )
                            else ...[
                              _buildTodaySummary(),
                              const SizedBox(height: 24),
                              _buildWeeklySection(),
                              const SizedBox(height: 24),
                              _buildLifetimeAchievements(),
                              const SizedBox(height: 24),
                              _buildStreakSection(),
                              const SizedBox(height: 120),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      children: [
        IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
        ),
        const SizedBox(width: 12),
        Text(
          'Statistics',
          style: AppTheme.heading3.copyWith(fontWeight: FontWeight.w900),
        ),
        const Spacer(),
        IconButton(
          onPressed: _loadStats,
          icon: const Icon(Icons.refresh_rounded, color: Colors.white),
        ),
      ],
    );
  }

  Widget _buildTodaySummary() {
    final cards = [
      _MetricCard(
        icon: Icons.fitness_center,
        gradientColors: const [Color(0xFF6A4CFF), Color(0xFF8B5DFF)],
        value: '$_todayPushups',
        label: 'Pushups today',
      ),
      _MetricCard(
        icon: Icons.timer_outlined,
        gradientColors: const [Color(0xFF2196F3), Color(0xFF03A9F4)],
        value: '$_todayTimeEarned min',
        label: 'Time earned',
      ),
      _MetricCard(
        icon: Icons.local_fire_department_outlined,
        gradientColors: const [Color(0xFFFFA726), Color(0xFFFF7043)],
        value: '$_currentStreak',
        label: 'Day streak',
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        // Always use horizontal layout for View All Today's Progress
        final rowChildren = <Widget>[];
        for (var i = 0; i < cards.length; i++) {
          rowChildren.add(Expanded(child: cards[i]));
          if (i != cards.length - 1) {
            rowChildren.add(const SizedBox(width: 16));
          }
        }
        return Row(children: rowChildren);
      },
    );
  }

  Widget _buildWeeklySection() {
    final totalPushups =
        _weeklyStats.fold<int>(0, (sum, stat) => sum + stat.pushups);
    final totalTime =
        _weeklyStats.fold<int>(0, (sum, stat) => sum + stat.timeEarnedMinutes);

    final startDate = _weeklyStats.isNotEmpty
        ? DateHelpers.yyyymmdd(_weeklyStats.first.date)
        : '';
    final endDate = _weeklyStats.isNotEmpty
        ? DateHelpers.yyyymmdd(_weeklyStats.last.date)
        : '';

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTheme.radius3xl),
        color: Colors.white.withValues(alpha: 0.05),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'This Week',
                      style: AppTheme.heading4.copyWith(fontSize: 22),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$startDate - $endDate',
                      style: AppTheme.bodySmall.copyWith(
                        color: AppTheme.textGray500,
                      ),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'Total pushups',
                    style: AppTheme.bodySmall
                        .copyWith(color: AppTheme.textGray500),
                  ),
                  Text(
                    '$totalPushups',
                    style: AppTheme.bodySmall.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 24),
          WeeklyBarChart(stats: _weeklyStats),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: _MiniSummaryCard(
                  title: 'Active Days',
                  value: _weeklyStats.where((s) => s.pushups > 0).length.toString(),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _MiniSummaryCard(
                  title: 'Time Earned',
                  value:
                      '${(totalTime / 60).floor()}h ${totalTime % 60}m',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLifetimeAchievements() {
    if (_lifetimeStats == null) return const SizedBox.shrink();
    final stats = _lifetimeStats!;

    // Define achievement items with dynamic data and consistent design
    final achievements = [
      _AchievementItemData(
        icon: Icons.fitness_center,
        label: 'Total Pushups',
        value: stats.totalPushups.toString(),
        gradient: const LinearGradient(
          colors: [Color(0xFF6A4CFF), Color(0xFF9F7BFF)],
        ),
      ),
      _AchievementItemData(
        icon: Icons.timer,
        label: 'Time Earned',
        value: '${(stats.totalTimeEarnedMinutes / 60).floor()}h ${stats.totalTimeEarnedMinutes % 60}m',
        gradient: const LinearGradient(
          colors: [Color(0xFFFF7043), Color(0xFFFF8A65)],
        ),
      ),
      _AchievementItemData(
        icon: Icons.local_fire_department,
        label: 'Best Streak',
        value: '${stats.bestStreak} days',
        gradient: const LinearGradient(
          colors: [Color(0xFFFFA726), Color(0xFFFFD54F)],
        ),
      ),
      _AchievementItemData(
        icon: Icons.emoji_events,
        label: 'Best Session',
        value: '${stats.bestSessionPushups} reps',
        gradient: const LinearGradient(
          colors: [Color(0xFF4CAF50), Color(0xFF66BB6A)],
        ),
      ),
    ];

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTheme.radius3xl),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        color: Colors.white.withValues(alpha: 0.04),
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFFC107), Color(0xFFFFA000)],
                  ),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(Icons.emoji_events, color: Colors.white),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  'Lifetime Achievements',
                  style: AppTheme.heading4,
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          // Use LayoutBuilder for responsive grid layout
          LayoutBuilder(
            builder: (context, constraints) {
              final availableWidth = constraints.maxWidth;
              // Calculate optimal item width for responsive layout
              const minItemWidth = 140.0;
              const maxItemsPerRow = 2;
              const spacing = 12.0;

              // Ensure we don't exceed available width
              final maxPossibleItems = ((availableWidth + spacing) / (minItemWidth + spacing)).floor().clamp(1, maxItemsPerRow);
              final totalSpacing = (maxPossibleItems - 1) * spacing;
              final itemWidth = ((availableWidth - totalSpacing) / maxPossibleItems).floorToDouble();

              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: achievements.map((achievement) {
                  return Container(
                    width: itemWidth,
                    height: 80, // Fixed height for symmetry, same as Streak Tracker approach
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      color: Colors.white.withValues(alpha: 0.05),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            gradient: achievement.gradient,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            achievement.icon,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                achievement.label,
                                style: AppTheme.bodySmall.copyWith(
                                  color: AppTheme.textGray500,
                                  fontSize: 12,
                                ),
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                achievement.value,
                                style: AppTheme.heading4.copyWith(fontSize: 14),
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildStreakSection() {
    final recentDays = _recentStats.takeLast(14);
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTheme.radius3xl),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        color: Colors.white.withValues(alpha: 0.03),
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Streak Tracker',
            style: AppTheme.heading4,
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: recentDays.map((stat) {
              final hasPushups = stat.pushups > 0;
              return Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  gradient: hasPushups
                      ? const LinearGradient(
                          colors: [Color(0xFFFFA726), Color(0xFFFF7043)],
                        )
                      : null,
                  color: hasPushups ? null : Colors.white.withValues(alpha: 0.05),
                  border: Border.all(
                    color: hasPushups
                        ? Colors.transparent
                        : Colors.white.withValues(alpha: 0.08),
                  ),
                ),
                child: Center(
                  child: Text(
                    stat.date.day.toString().padLeft(2, '0'),
                    style: AppTheme.labelSmall.copyWith(
                      color:
                          hasPushups ? Colors.white : AppTheme.textGray500,
                      fontSize: 12,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

}

class _MiniSummaryCard extends StatelessWidget {
  final String title;
  final String value;

  const _MiniSummaryCard({required this.title, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: Colors.white.withValues(alpha: 0.03),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              title,
              style: AppTheme.bodySmall.copyWith(
                color: AppTheme.textGray500,
                fontSize: 12,
              ),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
          const SizedBox(height: 8),
          Flexible(
            child: Text(
              value,
              style: AppTheme.heading4.copyWith(fontSize: 16),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
        ],
      ),
    );
  }
}



class _MetricCard extends StatelessWidget {
  final IconData icon;
  final List<Color> gradientColors;
  final String value;
  final String label;

  const _MetricCard({
    required this.icon,
    required this.gradientColors,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    // Use a fixed font size to ensure consistency across all cards
    const valueFontSize = 24.0;
    const labelFontSize = 12.0;
    const iconPadding = 12.0;
    const iconSize = 22.0;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTheme.radius3xl),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradientColors.map((c) => c.withValues(alpha: 0.7)).toList(),
        ),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(iconPadding),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: Colors.white, size: iconSize),
          ),
            const SizedBox(height: 16),
            Text(
              value,
              style: AppTheme.heading3.copyWith(
                fontSize: valueFontSize,
                letterSpacing: -0.5,
              ),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: AppTheme.bodySmall.copyWith(
                color: Colors.white.withValues(alpha: 0.75),
                fontSize: labelFontSize,
              ),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
        ],
      ),
    );
  }
}



class _AchievementItemData {
  final IconData icon;
  final String label;
  final String value;
  final LinearGradient gradient;

  const _AchievementItemData({
    required this.icon,
    required this.label,
    required this.value,
    required this.gradient,
  });
}

extension<T> on List<T> {
  List<T> takeLast(int count) {
    if (length <= count) return List<T>.from(this);
    return sublist(length - count);
  }
}

class _AnimatedStatsBackdrop extends StatefulWidget {
  @override
  State<_AnimatedStatsBackdrop> createState() => _AnimatedStatsBackdropState();
}

class _AnimatedStatsBackdropState extends State<_AnimatedStatsBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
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
              top: -140 + 80 * _controller.value,
              right: -120,
              child: _blurBlob(const Color(0xFF2196F3), 320),
            ),
            Positioned(
              bottom: -160 + 60 * (1 - _controller.value),
              left: -100,
              child: _blurBlob(const Color(0xFF6A4CFF), 300),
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
        color: color.withValues(alpha: 0.25),
        shape: BoxShape.circle,
      ),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 100, sigmaY: 100),
        child: const SizedBox.expand(),
      ),
    );
  }
}
