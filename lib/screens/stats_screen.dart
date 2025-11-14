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
  List<AchievementStatus> _achievements = const [];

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
      final achievementsFuture = StatsService.getAchievementStatuses();

      final results = await Future.wait([
        weeklyFuture,
        recentFuture,
        pushupsFuture,
        earnedFuture,
        streakFuture,
        lifetimeFuture,
        achievementsFuture,
      ]);

      if (!mounted) return;
      setState(() {
        _weeklyStats = results[0] as List<DailyStats>;
        _recentStats = results[1] as List<DailyStats>;
        _todayPushups = results[2] as int;
        _todayTimeEarned = results[3] as int;
        _currentStreak = results[4] as int;
        _lifetimeStats = results[5] as LifetimeStats;
        _achievements = results[6] as List<AchievementStatus>;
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
                final horizontalPadding =
                    constraints.maxWidth > 420 ? 32.0 : 20.0;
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
                              _buildLifetimeSection(),
                              const SizedBox(height: 24),
                              _buildStreakSection(),
                              const SizedBox(height: 24),
                              _buildAchievementsSection(),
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
        value: '${_todayTimeEarned} min',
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
        final isWide = constraints.maxWidth > 480;
        if (isWide) {
          final rowChildren = <Widget>[];
          for (var i = 0; i < cards.length; i++) {
            rowChildren.add(Expanded(child: cards[i]));
            if (i != cards.length - 1) {
              rowChildren.add(const SizedBox(width: 16));
            }
          }
          return Row(children: rowChildren);
        }
        final columnChildren = <Widget>[];
        for (var i = 0; i < cards.length; i++) {
          columnChildren.add(cards[i]);
          if (i != cards.length - 1) {
            columnChildren.add(const SizedBox(height: 16));
          }
        }
        return Column(children: columnChildren);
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
        color: Colors.white.withOpacity(0.05),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Column(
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
                  ),
                ],
              ),
              const Spacer(),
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

  Widget _buildLifetimeSection() {
    if (_lifetimeStats == null) return const SizedBox.shrink();
    final stats = _lifetimeStats!;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTheme.radius3xl),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
        color: Colors.white.withOpacity(0.04),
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
              Text(
                'Lifetime Achievements',
                style: AppTheme.heading4,
              ),
            ],
          ),
          const SizedBox(height: 20),
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth > 420;
              final tiles = [
                _LifetimeTile(
                  label: 'Total Pushups',
                  value: stats.totalPushups.toString(),
                ),
                _LifetimeTile(
                  label: 'Time Earned',
                  value:
                      '${(stats.totalTimeEarnedMinutes / 60).floor()}h ${stats.totalTimeEarnedMinutes % 60}m',
                ),
                _LifetimeTile(
                  label: 'Best Streak',
                  value: '${stats.bestStreak} days',
                ),
                _LifetimeTile(
                  label: 'Best Session',
                  value: '${stats.bestSessionPushups} reps',
                ),
              ];
              if (isWide) {
                final rowChildren = <Widget>[];
                for (var i = 0; i < tiles.length; i++) {
                  rowChildren.add(Expanded(child: tiles[i]));
                  if (i != tiles.length - 1) {
                    rowChildren.add(const SizedBox(width: 12));
                  }
                }
                return Row(children: rowChildren);
              }
              final columnChildren = <Widget>[];
              for (var i = 0; i < tiles.length; i++) {
                columnChildren.add(tiles[i]);
                if (i != tiles.length - 1) {
                  columnChildren.add(const SizedBox(height: 12));
                }
              }
              return Column(children: columnChildren);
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
        border: Border.all(color: Colors.white.withOpacity(0.08)),
        color: Colors.white.withOpacity(0.03),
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
                  color:
                      hasPushups ? null : Colors.white.withOpacity(0.05),
                  border: Border.all(
                    color: hasPushups
                        ? Colors.transparent
                        : Colors.white.withOpacity(0.08),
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

  Widget _buildAchievementsSection() {
    if (_achievements.isEmpty) return const SizedBox.shrink();
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTheme.radius3xl),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
        color: Colors.white.withOpacity(0.04),
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Achievements',
            style: AppTheme.heading4,
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final crossAxisCount = constraints.maxWidth > 480 ? 4 : 2;
              return GridView.builder(
                itemCount: _achievements.length,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.1,
                ),
                itemBuilder: (context, index) {
                  final achievement = _achievements[index];
                  final unlocked = achievement.unlocked;
                  return Container(
                    decoration: BoxDecoration(
                      borderRadius:
                          BorderRadius.circular(AppTheme.radius3xl),
                      border: Border.all(
                        color: unlocked
                            ? Colors.orange.withOpacity(0.6)
                            : Colors.white.withOpacity(0.06),
                      ),
                      gradient: LinearGradient(
                        colors: unlocked
                            ? [
                                const Color(0xFFFFA726).withOpacity(0.4),
                                const Color(0xFFFF7043).withOpacity(0.2),
                              ]
                            : [
                                Colors.white.withOpacity(0.04),
                                Colors.white.withOpacity(0.02),
                              ],
                      ),
                    ),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          achievement.emoji,
                          style: const TextStyle(fontSize: 32),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          achievement.title,
                          style: AppTheme.bodySmall.copyWith(
                            color: Colors.white,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          achievement.description,
                          style: AppTheme.labelSmall.copyWith(
                            color: AppTheme.textGray500,
                            fontSize: 12,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  );
                },
              );
            },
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
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: Colors.white.withOpacity(0.03),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTheme.bodySmall.copyWith(
              color: AppTheme.textGray500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: AppTheme.heading4,
          ),
        ],
      ),
    );
  }
}

class _LifetimeTile extends StatelessWidget {
  final String label;
  final String value;

  const _LifetimeTile({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: Colors.white.withOpacity(0.04),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTheme.bodySmall.copyWith(
              color: AppTheme.textGray500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: AppTheme.heading4.copyWith(fontSize: 24),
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
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTheme.radius3xl),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradientColors.map((c) => c.withOpacity(0.7)).toList(),
        ),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.18),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: Colors.white),
          ),
          const SizedBox(height: 16),
          Text(
            value,
            style: AppTheme.heading3.copyWith(
              fontSize: 30,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: AppTheme.bodySmall.copyWith(
              color: Colors.white.withOpacity(0.75),
            ),
          ),
        ],
      ),
    );
  }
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
        color: color.withOpacity(0.25),
        shape: BoxShape.circle,
      ),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 100, sigmaY: 100),
        child: const SizedBox.expand(),
      ),
    );
  }
}
