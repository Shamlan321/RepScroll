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
      final todaySavedMinutes = await StatsService.getTodayTimeSaved();
      final rawStats = await StatsService.getDailyStats(days: 7);
      
      if (mounted) {
        setState(() {
          _totalReps = lifetimePushups;
          _savedTimeHours = todaySavedMinutes / 60.0;
          _weeklyStats = rawStats;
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
    // Determine safe height
    final safePadding = MediaQuery.of(context).padding;
    // We basically want to fill the screen
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Stack(
        children: [
          // Background Gradient (Darker)
          Positioned.fill(
             child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF0F172A), Color(0xFF020617)], 
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ),

          // Main Content
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                   // 1. Header (Fixed Height)
                  const SizedBox(height: 80), // Increased top spacing
                  _buildHeader(),
                  
                  // 2. Timer & Action (Flexible - Increased dominance)
                  Expanded(
                    flex: 4, 
                    child: _buildTimeBankSection(),
                  ),

                  // 3. Compact Stats (Fixed/Flexible)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16), // Increased vertical spacing
                    child: _buildCompactStatsRow(),
                  ),

                  // 4. Graph (Flexible - Reduced dominance)
                   Expanded(
                    flex: 3, // Reduced from 4
                    child: _buildGraphSection(),
                  ),
                  
                  const SizedBox(height: 24), // Increased bottom spacing

                  // 5. Protected Apps (Fixed small)
                  SizedBox(
                    height: 100, 
                    child: _buildProtectedAppsSection(),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return SizedBox(
      height: 50,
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
                      style: AppTheme.labelLarge.copyWith(color: const Color(0xFFFB923C)),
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
    );
  }

  Widget _buildTimeBankSection() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'AVAILABLE SCREEN TIME',
          style: AppTheme.labelLarge.copyWith(color: AppTheme.textSecondary, letterSpacing: 1.2),
        ),
        const SizedBox(height: 4),
        Expanded(
          child: StreamBuilder<int>(
            stream: TimeBankManager.balanceStream,
            initialData: 0,
            builder: (context, snapshot) {
              final balance = snapshot.data ?? 0;
              final minutes = balance ~/ 60;
              final seconds = balance % 60;
              return FittedBox(
                fit: BoxFit.contain,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      '$minutes',
                      style: const TextStyle(
                        fontFamily: 'RobotoMono',
                        fontSize: 48, // Reduced from 60
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      ':',
                      style: TextStyle(
                        fontFamily: 'RobotoMono',
                        fontSize: 32, // Reduced from 40
                        fontWeight: FontWeight.w300,
                        color: Colors.white.withOpacity(0.5),
                      ),
                    ),
                    Text(
                      seconds.toString().padLeft(2, '0'),
                      style: const TextStyle(
                        fontFamily: 'RobotoMono',
                        fontSize: 48, // Reduced from 60
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        NeonButton(
          text: 'Earn More Time',
          icon: Icons.arrow_forward,
          fullWidth: false, // compact
          onPressed: () async {
            await Navigator.push(
              context,
              SmoothPageRoute(page: const ExerciseScreen()),
            );
            _loadData(); 
          },
        ),
      ],
    );
  }

  Widget _buildCompactStatsRow() {
    return Row(
      children: [
        Expanded(
          child: _buildStatItem(
            label: 'TOTAL REPS',
            value: '$_totalReps',
            icon: Icons.fitness_center,
            color: AppTheme.secondary,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatItem(
            label: 'SAVED TODAY',
            value: '${_savedTimeHours.toStringAsFixed(1)}h',
            icon: Icons.timer,
            color: AppTheme.success,
          ),
        ),
      ],
    );
  }

  Widget _buildStatItem({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.surface.withOpacity(0.5),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary, fontWeight: FontWeight.bold)),
              const SizedBox(height: 2),
              Text(value, style: const TextStyle(fontSize: 20, color: Colors.white, fontWeight: FontWeight.bold)),
            ],
          ),
          Icon(icon, color: color, size: 20),
        ],
      ),
    );
  }

  Widget _buildGraphSection() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      decoration: BoxDecoration(
        color: AppTheme.surface.withOpacity(0.3),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppTheme.surfaceHighlight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                const Icon(Icons.bar_chart, color: AppTheme.primary, size: 16),
                const SizedBox(width: 8),
                Text('Activity (7 Days)', style: AppTheme.labelLarge.copyWith(color: AppTheme.textSecondary)),
              ],
            ),
          ),
           Expanded(
            child: WeeklyBarChart(
              stats: _weeklyStats,
              isLoading: _isLoadingStats,
              barWidth: 12, // slightly thinner for compact view
              // Height is now handled by parent Expanded
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProtectedAppsSection() {
    if (_isLoadingApps) return const Center(child: CircularProgressIndicator());
    
    if (_blockedAppIcons.isEmpty) {
      return Center(
        child: Text(
          'No apps protected',
          style: AppTheme.bodyMedium.copyWith(color: AppTheme.textDim),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min, // shrink wrap
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text('PROTECTED APPS', style: AppTheme.labelSmall.copyWith(color: AppTheme.textSecondary)),
        ),
        Expanded(
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _blockedAppIcons.length,
            separatorBuilder: (_, __) => const SizedBox(width: 16),
            itemBuilder: (context, index) {
              final app = _blockedAppIcons[index];
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 50, // Smaller icons
                    height: 50,
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceHighlight,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppTheme.surfaceHighlight),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: AppIcon(
                        packageName: app.packageName,
                        initialIconBytes: app.iconBytes,
                        size: 50,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    width: 50,
                    child: Text(
                      app.appName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: AppTheme.labelSmall.copyWith(fontSize: 9),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
