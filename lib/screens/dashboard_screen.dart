import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../widgets/design_system/glass_container.dart';
import '../widgets/design_system/neon_button.dart';
import '../widgets/weekly_bar_chart.dart';
import '../services/time_bank_manager.dart';
import '../services/blocked_apps_service.dart';
import '../services/stats_service.dart';
import '../services/app_usage_monitor.dart';
import '../services/installed_apps_service.dart';
import '../models/stats_models.dart';
import 'exercise_screen.dart';
import 'settings_screen.dart';
import '../widgets/expandable_stats_card.dart';
import '../widgets/app_icon.dart';
import '../utils/smooth_page_route.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  // Chart data
  List<DailyStats> _weeklyStats = [];
  bool _isLoadingStats = true;
  
  // Stats
  int _totalReps = 0;
  double _savedTimeHours = 0.0;
  
  // Apps
  List<InstalledApp> _blockedAppIcons = [];
  bool _isLoadingApps = true;

  @override
  void initState() {
    super.initState();
    _loadData();
    // Ensure monitoring is active when dashboard is loaded
    AppUsageMonitor.start();
  }

  Future<void> _loadData() async {
    // Fire and forget balance refresh
    TimeBankManager.refreshBalance();
    
    await Future.wait([
      _loadBlockedApps(),
      _loadStats(),
    ]);
  }

  Future<void> _loadBlockedApps() async {
    if (!mounted) return;
    setState(() => _isLoadingApps = true);
    
    try {
      final blockedPackageNames = await BlockedAppsService.getBlockedApps();
      final allApps = await InstalledAppsService.getInstalledApps();
      
      if (mounted) {
        setState(() {
          _blockedAppIcons = allApps
              .where((app) => blockedPackageNames.contains(app.packageName))
              .toList();
          _isLoadingApps = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading blocked apps: $e');
      if (mounted) setState(() => _isLoadingApps = false);
    }
  }

  Future<void> _loadStats() async {
    if (!mounted) return;
    setState(() => _isLoadingStats = true);
    
    try {
      final lifetimePushups = await StatsService.getLifetimePushups();
      final todaySavedMinutes = await StatsService.getTodayTimeSaved(); // Updated calculation
      
      // Get 7 days of stats. StatsService now returns them in chronological order (Oldest -> Newest)
      // by convention from our implementation plan (or we fix it in service).
      // Assuming getDailyStats returns [Today, Yesterday...] (Descending) based on previous analysis.
      // If we want [Oldest...Today], we need to reverse it.
      // Wait, user complained "next day is Thursday then Wednesday".
      // This implies it WAS drawing Right-to-Left or data was Descending.
      // Charts usually draw index 0 at Left.
      // If data is [Today, Yesterday, ...], then Index 0 (Left) is Today.
      // We want Today at Right. So we DO need to reverse it to [..., Yesterday, Today].
      // So existing code `weeklyStats.reversed.toList()` WAS trying to fix this.
      // If user sees reverse order, maybe `getDailyStats` is ALREADY chronological?
      final rawStats = await StatsService.getDailyStats(days: 7);
      
      // Let's check StatsService implementation of getDailyStats:
      // it iterates i from days-1 down to 0.
      // i=6 (oldest), i=0 (today).
      // it adds to list. So list is [Oldest, ..., Today].
      // So checking previous code: `_weeklyStats = weeklyStats.reversed.toList();`
      // This made it [Today, ..., Oldest]! which is why graph was backwards (Today at Left).
      // FIX: Do NOT reverse it.
      
      if (mounted) {
        setState(() {
          _totalReps = lifetimePushups;
          _savedTimeHours = todaySavedMinutes / 60.0;
          _weeklyStats = rawStats; // Use chronological order
          _isLoadingStats = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading stats: $e');
      if (mounted) setState(() => _isLoadingStats = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Stack(
        children: [
          // Background Gradient
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: MediaQuery.of(context).size.height * 0.5,
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF1E1B4B), Color(0xFF020617)], // Indigo-950 to Slate-950
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ),

          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 100),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        FutureBuilder<int>(
                          future: StatsService.getCurrentStreak(),
                          initialData: 0,
                          builder: (context, snapshot) {
                            final streak = snapshot.data ?? 0;
                            return Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: AppTheme.accent.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: AppTheme.accent.withOpacity(0.2)),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.bolt, color: AppTheme.accent, size: 16),
                                  const SizedBox(width: 4),
                                  Text(
                                    '$streak Day Streak',
                                    style: AppTheme.labelLarge.copyWith(color: const Color(0xFFFB923C)), // Orange-400
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                        GestureDetector(
                          onTap: () async {
                            await Navigator.push(
                              context,
                              SmoothPageRoute(page: const SettingsScreen()),
                            );
                            // Refresh logic when returning from settings
                            _loadData(); 
                          },
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: AppTheme.surfaceHighlight.withOpacity(0.5),
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white.withOpacity(0.1)),
                            ),
                            child: const Icon(Icons.settings, color: AppTheme.textSecondary, size: 20),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Main Stats Card
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: GlassContainer(
                      width: double.infinity,
                      child: Column(
                        children: [
                          Text(
                            'AVAILABLE SCREEN TIME',
                            style: AppTheme.labelLarge.copyWith(color: AppTheme.textSecondary),
                          ),
                          const SizedBox(height: 16),
                          StreamBuilder<int>(
                            stream: TimeBankManager.balanceStream,
                            initialData: 0,
                            builder: (context, snapshot) {
                              final balance = snapshot.data ?? 0;
                              final minutes = balance ~/ 60;
                              final seconds = balance % 60;
                              return Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.baseline,
                                textBaseline: TextBaseline.alphabetic,
                                children: [
                                  Text(
                                    '$minutes',
                                    style: AppTheme.displayLarge.copyWith(fontSize: 64),
                                  ),
                                  Text(
                                    ':',
                                    style: AppTheme.displayLarge.copyWith(fontSize: 40, color: AppTheme.textDim),
                                  ),
                                  Text(
                                    seconds.toString().padLeft(2, '0'),
                                    style: AppTheme.displayLarge.copyWith(fontSize: 64),
                                  ),
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Minutes remaining',
                            style: AppTheme.bodyMedium,
                          ),
                          const SizedBox(height: 32),
                          NeonButton(
                            text: 'Earn More Time',
                            icon: Icons.arrow_forward,
                            fullWidth: true,
                            onPressed: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const ExerciseScreen()),
                              );
                              _loadData(); // Refresh on return
                            },
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Stats Card
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
                    child: ExpandableStatsCard(
                      totalReps: _totalReps,
                      todayTimeSavedHours: _savedTimeHours,
                    ),
                  ),

                  // Activity Chart
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: AppTheme.surface.withOpacity(0.5),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: AppTheme.surfaceHighlight),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.bar_chart, color: AppTheme.primary, size: 20),
                                  const SizedBox(width: 8),
                                  Text('Activity', style: AppTheme.titleLarge),
                                ],
                              ),
                              Text('Last 7 Days', style: AppTheme.bodyMedium),
                            ],
                          ),
                          const SizedBox(height: 24),
                          // New Eye-Candy Component
                          WeeklyBarChart(
                            stats: _weeklyStats,
                            isLoading: _isLoadingStats,
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Protected Apps
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Protected Apps', style: AppTheme.titleLarge),
                        const SizedBox(height: 16),
                        _isLoadingApps 
                            ? const Center(child: CircularProgressIndicator())
                            : SizedBox(
                                height: 90,
                                child: _blockedAppIcons.isEmpty
                                    ? Center(
                                        child: Text(
                                          'No apps protected',
                                          style: AppTheme.bodyMedium.copyWith(color: AppTheme.textDim),
                                        ),
                                      )
                                    : ListView.separated(
                                        scrollDirection: Axis.horizontal,
                                        itemCount: _blockedAppIcons.length,
                                        separatorBuilder: (_, __) => const SizedBox(width: 16),
                                        itemBuilder: (context, index) {
                                          final app = _blockedAppIcons[index];
                                          return Column(
                                            children: [
                                              Container(
                                                width: 64,
                                                height: 64,
                                                decoration: BoxDecoration(
                                                  color: AppTheme.surfaceHighlight,
                                                  borderRadius: BorderRadius.circular(16),
                                                  border: Border.all(color: AppTheme.surfaceHighlight),
                                                ),
                                                child: ClipRRect(
                                                  borderRadius: BorderRadius.circular(16),
                                                  child: AppIcon(
                                                    packageName: app.packageName,
                                                    initialIconBytes: app.iconBytes,
                                                    size: 64,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              SizedBox(
                                                width: 64,
                                                child: Text(
                                                  app.appName,
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                  textAlign: TextAlign.center,
                                                  style: AppTheme.labelSmall,
                                                ),
                                              ),
                                            ],
                                          );
                                        },
                                      ),
                              ),
                            ],
                          ),
                        ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
