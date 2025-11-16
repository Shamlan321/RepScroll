import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';

// Services
import 'services/time_bank_manager.dart';
import 'services/notification_service.dart';
import 'services/app_usage_monitor.dart';
import 'services/stats_service.dart';
import 'services/blocked_apps_service.dart';
import 'services/installed_apps_service.dart';

// Screens
import 'screens/splash_screen.dart';
import 'screens/onboarding/welcome_screen.dart';
import 'screens/onboarding/permissions_screen.dart';
import 'screens/onboarding/setup_screen.dart';
import 'screens/onboarding/daily_usage_screen.dart';
import 'screens/onboarding/target_screen_time_screen.dart';
import 'screens/onboarding/app_selection_onboarding_screen.dart';
import 'screens/exercise_screen.dart';
import 'screens/block_overlay_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/app_selection_screen.dart';
import 'screens/stats_screen.dart';

// Models & Providers
import 'providers/settings_provider.dart';
import 'theme/app_theme.dart';
import 'models/stats_models.dart';
import 'widgets/gradient_background.dart';
import 'utils/date_helpers.dart';
import 'widgets/weekly_bar_chart.dart';

// Helper function for fire-and-forget async operations
void unawaited(Future<void> future) {
  future.catchError((error, stackTrace) {
    debugPrint('Background initialization error: $error');
    debugPrintStack(stackTrace: stackTrace);
  });
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize FlutterForegroundTask to keep app alive in background
  FlutterForegroundTask.init(
    androidNotificationOptions: AndroidNotificationOptions(
      channelId: 'fitscroll_monitor',
      channelName: 'RepScroll Monitor',
      channelDescription: 'Keeps RepScroll running to track Instagram usage',
      channelImportance: NotificationChannelImportance.HIGH,
      priority: NotificationPriority.HIGH,
      iconData: const NotificationIconData(
        resType: ResourceType.mipmap,
        resPrefix: ResourcePrefix.ic,
        name: 'launcher',
      ),
    ),
    iosNotificationOptions: const IOSNotificationOptions(
      showNotification: true,
      playSound: false,
    ),
    foregroundTaskOptions: const ForegroundTaskOptions(
      interval: 5000, // Check every 5 seconds
      isOnceEvent: false,
      autoRunOnBoot: true,
      allowWakeLock: true,
      allowWifiLock: true,
    ),
  );
  
  // Move heavy initialization to background after app launch
  // Only initialize critical services synchronously
  unawaited(TimeBankManager.initialize());
  unawaited(NotificationService.initialize());
  // Don't start AppUsageMonitor immediately - let splash screen handle it

  // Set up method channels for overlay and navigation
  const MethodChannel overlayChannel = MethodChannel('com.fitscroll.app/overlay');
  overlayChannel.setMethodCallHandler((call) async {
    print('[Main] Overlay channel method call received: ${call.method}');
    if (call.method == 'openExercise') {
      print('[Main] Navigating to exercise screen');
      print('[Main] App state key current state: ${_appStateKey.currentState}');
      print('[Main] App is ready: $_appIsReady');
      _navigateToExercise = true;

      // If app is ready, trigger navigation handling
      if (_appIsReady && _appStateKey.currentState != null) {
        print('[Main] App is ready, triggering navigation');
        // Trigger navigation by calling handlePendingNavigation
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _appStateKey.currentState?._handlePendingNavigation();
        });
      } else {
        print('[Main] App not ready yet, navigation will be handled when ready');
      }
    }
  });

  // Navigation method channel for showing/hiding block overlays
  const MethodChannel navigationChannel = MethodChannel('com.fitscroll.app/navigation');
  navigationChannel.setMethodCallHandler((call) async {
    print('[Main] Navigation channel method call received: ${call.method}');
    if (call.method == 'showBlockOverlay') {
      print('[Main] Showing block overlay screen');
      final args = call.arguments as Map<dynamic, dynamic>?;
      final appName = args?['appName'] as String? ?? 'This app';

      // Navigate to block overlay screen
      try {
        if (navigatorKey.currentState != null) {
          navigatorKey.currentState!.pushNamed('/block', arguments: {'appName': appName});
          print('[Main] Successfully navigated to block overlay');
        } else {
          print('[Main] Could not show block overlay: navigatorKey is null');
        }
      } catch (e) {
        print('[Main] Error showing block overlay: $e');
      }
    } else if (call.method == 'hideBlockOverlay') {
      print('[Main] Hiding block overlay screen');

      // Try to pop the overlay screen if it's on top
      try {
        if (navigatorKey.currentState != null) {
          navigatorKey.currentState!.maybePop();
          print('[Main] Successfully attempted to hide block overlay');
        } else {
          print('[Main] Could not hide block overlay: navigatorKey is null');
        }
      } catch (e) {
        print('[Main] Error hiding block overlay: $e');
      }
    }
  });

  runApp(MyApp(key: _appStateKey));
}

bool _navigateToExercise = false;
bool _appIsReady = false;
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
final GlobalKey<_MyAppState> _appStateKey = GlobalKey<_MyAppState>();

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    
    // Handle navigation when app becomes active
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _handlePendingNavigation();
    });
  }

  void _handlePendingNavigation() {
    if (_navigateToExercise && mounted && _appIsReady) {
      print('[Main] Processing navigation to exercise screen');
      
      // Use a small delay to ensure the app is fully ready
      Future.delayed(const Duration(milliseconds: 300), () {
        if (!mounted) {
          print('[Main] Widget unmounted, skipping navigation');
          return;
        }
        
      _navigateToExercise = false;
      
      // Check if we're already on the exercise screen
      final currentRoute = ModalRoute.of(context)?.settings.name;
      print('[Main] Current route: $currentRoute');
      
      if (currentRoute == '/exercise') {
        print('[Main] Already on exercise screen, skipping navigation');
        return;
      }
      
      // Use navigatorKey for more reliable navigation
      if (navigatorKey.currentState != null) {
        print('[Main] Using navigatorKey to navigate to /exercise');
          try {
            // Pop to root first if needed, then navigate
            navigatorKey.currentState!.popUntil((route) => route.isFirst);
            navigatorKey.currentState!.pushReplacementNamed('/exercise');
            print('[Main] Navigation successful with pushReplacementNamed');
          } catch (e, stackTrace) {
            print('[Main] Navigation failed with navigatorKey: $e');
            print('[Main] Stack trace: $stackTrace');
            // Fallback: try pushNamed
        try {
          navigatorKey.currentState!.pushNamed('/exercise');
              print('[Main] Fallback navigation with pushNamed successful');
            } catch (e2) {
              print('[Main] Fallback navigation also failed: $e2');
            }
        }
      } else {
        print('[Main] navigatorKey is null, trying regular navigation');
        try {
            Navigator.of(context).pushReplacementNamed('/exercise');
            print('[Main] Navigation successful with regular Navigator pushReplacementNamed');
        } catch (e) {
          print('[Main] Navigation failed with regular Navigator: $e');
            // Fallback
            try {
              Navigator.of(context).pushNamed('/exercise');
              print('[Main] Fallback navigation with pushNamed successful');
            } catch (e2) {
              print('[Main] All navigation attempts failed: $e2');
            }
          }
        }
      });
    } else {
      print('[Main] Navigation conditions not met: navigateToExercise=$_navigateToExercise, mounted=$mounted, appReady=$_appIsReady');
    }
  }
  
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      print('[Main] App resumed, checking for pending navigation');
      // Handle any pending navigation when app resumes
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _handlePendingNavigation();
      });
    }
  }
  
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<SettingsProvider>(
      create: (_) => SettingsProvider(),
      child: MaterialApp(
        navigatorKey: navigatorKey,
        title: 'RepScroll',
        theme: AppTheme.darkTheme,
        home: const SplashScreen(),
        routes: {
          '/onboarding': (context) => const WelcomeScreen(),
          '/onboarding/permissions': (context) => const PermissionsScreen(),
          '/onboarding/setup': (context) => const SetupScreen(),
          '/onboarding/daily-usage': (context) => const DailyUsageScreen(),
          '/onboarding/target-screen-time': (context) => const TargetScreenTimeScreen(),
          '/onboarding/app-selection': (context) => const AppSelectionOnboardingScreen(),

          '/exercise': (context) => const ExerciseScreen(),
          '/settings': (context) => const SettingsScreen(),
          '/app-selection': (context) => const AppSelectionScreen(),
          '/stats': (context) => const StatsScreen(),
          '/block': (context) => const BlockOverlayScreen(),
          '/dashboard': (context) => const _DashboardPage(),
        },
        builder: (context, child) {
          // Mark app as ready when builder is called
          if (!_appIsReady) {
            print('[Main] App is now ready');
            _appIsReady = true;
            // Check if we have pending navigation
            if (_navigateToExercise) {
              print('[Main] Found pending navigation, processing...');
              WidgetsBinding.instance.addPostFrameCallback((_) {
                _handlePendingNavigation();
              });
            }
          }
          
          // Handle navigation in builder as well for robustness
          if (_navigateToExercise) {
            print('[Main] Processing navigation in builder');
            _navigateToExercise = false;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              _handlePendingNavigation();
            });
          }
          return child ?? const SizedBox();
        },
      ),
    );
  }
}

class _DashboardPage extends StatefulWidget {
  const _DashboardPage();

  @override
  State<_DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<_DashboardPage>
    with WidgetsBindingObserver {
  bool _loading = true;
  int _balanceSeconds = 0;
  int _todayPushups = 0;
  int _todayTimeEarned = 0;
  int _currentStreak = 0;
  int _bestStreak = 0;
  List<DailyStats> _weeklyStats = const [];
  List<String> _blockedApps = const [];
  Map<String, String> _packageNameToAppName = const {};

  StreamSubscription<int>? _balanceSubscription;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _balanceSubscription = TimeBankManager.balanceStream.listen((seconds) {
      if (!mounted) return;
      setState(() => _balanceSeconds = seconds);
    });
    _loadData();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _balanceSubscription?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadData();
    }
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    
    try {
      setState(() => _loading = true);
      
      // Load critical data first, then secondary data
      await StatsService.ensureDailyStatsUpToDate();
      
      // Critical data - affects main UI
      final criticalResults = await Future.wait([
        TimeBankManager.getBalanceSeconds(),
        StatsService.getTodayPushups(),
        StatsService.getTodayTimeEarned(),
      ]);
      
      if (!mounted) return;
      
      // Update UI with critical data first
      setState(() {
        _balanceSeconds = criticalResults[0] as int;
        _todayPushups = criticalResults[1] as int;
        _todayTimeEarned = criticalResults[2] as int;
      });
      
      // Load secondary data in background
      final secondaryResults = await Future.wait([
        StatsService.getCurrentStreak(),
        StatsService.getBestStreak(),
        StatsService.getDailyStats(days: 7),
        BlockedAppsService.getBlockedApps(),
        InstalledAppsService.getInstalledApps(),
      ]);
      
      if (!mounted) return;
      
      final List<String> blockedApps = (secondaryResults[3] as List<String>).toList()..sort();
      final List<InstalledApp> installedApps = secondaryResults[4] as List<InstalledApp>;
      
      // Create app name mapping
      final Map<String, String> packageNameToAppName = {
        for (final app in installedApps) app.packageName: app.appName
      };
      
      setState(() {
        _currentStreak = secondaryResults[0] as int;
        _bestStreak = secondaryResults[1] as int;
        _weeklyStats = secondaryResults[2] as List<DailyStats>;
        _blockedApps = blockedApps;
        _packageNameToAppName = packageNameToAppName;
        _loading = false;
      });
    } catch (e) {
      debugPrint('[Dashboard] Error loading data: $e');
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final balanceMinutes = (_balanceSeconds / 60).floor();

    return Scaffold(
      backgroundColor: Colors.black,
      body: GradientBackground(
        overlay: _AnimatedNebula(),
        child: SafeArea(
          child: RefreshIndicator(
            onRefresh: _loadData,
            color: AppTheme.primaryAccent,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final horizontalPadding =
                    constraints.maxWidth > 420 ? 32.0 : 20.0;
                return CustomScrollView(
                  physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  // Cache extent for better performance
                  cacheExtent: MediaQuery.of(context).size.height * 2,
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
                              ..._buildSkeletonContent()
                            else ...[
                              TweenAnimationBuilder<double>(
                                duration: const Duration(milliseconds: 300),
                                tween: Tween(begin: 0.0, end: 1.0),
                                builder: (context, value, child) {
                                  return Opacity(
                                    opacity: value,
                                    child: Transform.translate(
                                      offset: Offset(0, 20 * (1 - value)),
                                      child: _buildStreakCard(),
                                    ),
                                  );
                                },
                              ),
                              const SizedBox(height: 24),
                              TweenAnimationBuilder<double>(
                                duration: const Duration(milliseconds: 400),
                                tween: Tween(begin: 0.0, end: 1.0),
                                builder: (context, value, child) {
                                  return Opacity(
                                    opacity: value,
                                    child: Transform.translate(
                                      offset: Offset(0, 20 * (1 - value)),
                                      child: _buildTodaySection(balanceMinutes),
                                    ),
                                  );
                                },
                              ),
                              const SizedBox(height: 24),
                              // Lazy load these components
                              // Optimized section loading with single animation controller
                              if (_loading) ..._buildSkeletonContent() else ...[
                                // Cache extent for fast scrolling
                                _OptimizedDashboardSection(
                                  delay: 0,
                                  child: _buildStatisticsOption(),
                                ),
                                const SizedBox(height: 24),
                                _OptimizedDashboardSection(
                                  delay: 100,
                                  child: _buildWeeklyChart(),
                                ),
                                const SizedBox(height: 24),
                                _OptimizedDashboardSection(
                                  delay: 200,
                                  child: _buildSelectedApps(context),
                                ),
                                const SizedBox(height: 24),
                                _OptimizedDashboardSection(
                                  delay: 300,
                                  child: _buildQuickActions(context),
                                ),
                              ],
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
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: _loading ? null : _buildFloatingActionButton(context),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final date = DateHelpers.nowLocal();
    final formattedDate =
        '${DateHelpers.formatHm(date)} · ${DateHelpers.yyyymmdd(date)}';

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'RepScroll',
              style: AppTheme.heading3.copyWith(
                fontWeight: FontWeight.w900,
                letterSpacing: -0.5,
              ),
            ),
            Text(
              formattedDate,
              style: AppTheme.bodySmall.copyWith(
                color: AppTheme.textGray500,
              ),
            ),
          ],
          ),
          IconButton(
          onPressed: () {
            debugPrint('[Dashboard] Settings icon tapped');
            Navigator.of(context).pushNamed('/settings');
          },
          icon: const Icon(Icons.settings, color: Colors.white),
        ),
      ],
    );
  }

  Widget _buildStreakCard() {
    final progress = _bestStreak == 0
        ? 0.0
        : (_currentStreak / _bestStreak).clamp(0.0, 1.0);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTheme.radius3xl),
        border: Border.all(color: Colors.orange.withOpacity(0.2)),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0x66FF8C42),
            Color(0x331C0F45),
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [Color(0xFFFFA726), Color(0xFFFF7043)],
                  ),
                ),
                child: const Icon(
                  Icons.local_fire_department_outlined,
                  color: Colors.white,
                  size: 32,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Current Streak',
                      style: AppTheme.bodySmall
                          .copyWith(color: AppTheme.textGray400),
                    ),
                    Text(
                      '$_currentStreak days',
                      style: AppTheme.heading4,
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'Best',
                    style: AppTheme.bodySmall
                        .copyWith(color: AppTheme.textGray400),
                  ),
                  Text(
                    '$_bestStreak days',
                    style: AppTheme.bodySmall.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: Colors.white.withOpacity(0.1),
              valueColor: const AlwaysStoppedAnimation<Color>(
                Color(0xFFFFA726),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTodaySection(int balanceMinutes) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Today\'s Progress',
              style: AppTheme.heading4,
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pushNamed('/stats'),
              style: AppTheme.ghostButtonStyle,
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('View all'),
                  SizedBox(width: 4),
                  Icon(Icons.chevron_right, size: 18),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            // Always use horizontal layout for today's progress widgets
            final cardsWidgets = [
              Expanded(
                child: _MetricCard(
                  icon: Icons.fitness_center,
                  gradientColors: const [Color(0xFF6A4CFF), Color(0xFF7C83FF)],
                  value: '$_todayPushups',
                  label: 'Pushups',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _MetricCard(
                  icon: Icons.timer,
                  gradientColors: const [Color(0xFF2196F3), Color(0xFF00BCD4)],
                  value: '${_todayTimeEarned}m',
                  label: 'Earned',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _MetricCard(
                  icon: Icons.bolt,
                  gradientColors: const [Color(0xFF34D399), Color(0xFF10B981)],
                  value: '${balanceMinutes.clamp(0, 999)}m',
                  label: 'Remaining',
                ),
              ),
            ];

            return Row(
              children: cardsWidgets,
            );
          },
        ),
      ],
    );
  }

  Widget _buildWeeklyChart() {
    if (_weeklyStats.isEmpty) return const SizedBox.shrink();
    final totalPushups =
        _weeklyStats.fold<int>(0, (sum, stat) => sum + stat.pushups);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTheme.radius3xl),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
        color: Colors.white.withOpacity(0.05),
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'This Week',
                style: AppTheme.heading4.copyWith(fontSize: 22),
              ),
              Text(
                '$totalPushups pushups',
                style: AppTheme.bodySmall.copyWith(
                  color: AppTheme.textGray400,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          WeeklyBarChart(stats: _weeklyStats),
        ],
      ),
    );
  }

  Widget _buildStatisticsOption() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTheme.radius3xl),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
        color: Colors.white.withOpacity(0.05),
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Statistics Option',
                style: AppTheme.heading4,
              ),
              TextButton.icon(
                onPressed: () => Navigator.of(context).pushNamed('/stats'),
                style: AppTheme.ghostButtonStyle,
                icon: const Icon(Icons.auto_graph_outlined, size: 18),
                label: const Text('View All'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'View detailed statistics and progress tracking',
            style: AppTheme.bodySmall.copyWith(
              color: AppTheme.textGray400,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSelectedApps(BuildContext context) {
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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Selected Apps',
                style: AppTheme.heading4,
              ),
              TextButton.icon(
                onPressed: () =>
                    Navigator.of(context).pushNamed('/app-selection').then(
                          (_) => _loadData(),
                        ),
                style: AppTheme.ghostButtonStyle,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Manage'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_blockedApps.isEmpty)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'No apps selected yet',
                  style: AppTheme.bodySmall.copyWith(color: Colors.white),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: () =>
                      Navigator.of(context).pushNamed('/app-selection'),
                  style: AppTheme.primaryButtonStyle,
                  child: const Text('Add apps to block'),
                ),
              ],
            )
          else
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: _blockedApps.map((package) {
                final displayName = _getAppNameForPackage(package);
                return Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Colors.white.withOpacity(0.1)),
                    color: Colors.white.withOpacity(0.05),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.apps, size: 18, color: Colors.white),
                      const SizedBox(width: 8),
                      Text(
                        displayName,
                        style: AppTheme.bodySmall.copyWith(
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  Widget _buildQuickActions(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 480;
        final children = [
          _QuickActionCard(
            title: 'Blocking Overlay',
            subtitle: 'Preview experience',
            icon: Icons.visibility_outlined,
            onTap: () => Navigator.of(context).pushNamed('/block'),
          ),
          _QuickActionCard(
            title: 'Statistics',
            subtitle: 'View detailed stats',
            icon: Icons.auto_graph_outlined,
            onTap: () => Navigator.of(context).pushNamed('/stats'),
          ),
        ];
        if (isWide) {
          final rowChildren = <Widget>[];
          for (var i = 0; i < children.length; i++) {
            rowChildren.add(Expanded(child: children[i]));
            if (i != children.length - 1) {
              rowChildren.add(const SizedBox(width: 16));
            }
          }
          return Row(children: rowChildren);
        }
        final columnChildren = <Widget>[];
        for (var i = 0; i < children.length; i++) {
          columnChildren.add(children[i]);
          if (i != children.length - 1) {
            columnChildren.add(const SizedBox(height: 16));
          }
        }
        return Column(children: columnChildren);
      },
    );
  }

  Widget _buildFloatingActionButton(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: ElevatedButton.icon(
        onPressed: () async {
          await Navigator.of(context).pushNamed('/exercise');
          await _loadData();
        },
        style: AppTheme.primaryButtonStyleLarge.copyWith(
          padding: MaterialStateProperty.all(
            const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
          ),
          backgroundColor: const MaterialStatePropertyAll(
            Color(0xFF6A4CFF),
          ),
          foregroundColor: const MaterialStatePropertyAll(Colors.white),
        ),
        icon: const Icon(Icons.fitness_center),
        label: const Text(
          'START PUSHUPS',
          style: TextStyle(letterSpacing: 0.5),
        ),
      ),
    );
  }

  List<Widget> _buildSkeletonContent() {
    return [
      _SkeletonCard(height: 160), // Streak card
      const SizedBox(height: 24),
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SkeletonLine(width: 140, height: 24),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _SkeletonCard(height: 120)),
              const SizedBox(width: 12),
              Expanded(child: _SkeletonCard(height: 120)),
              const SizedBox(width: 12),
              Expanded(child: _SkeletonCard(height: 120)),
            ],
          ),
        ],
      ),
      const SizedBox(height: 24),
      _SkeletonCard(height: 120), // Statistics option
      const SizedBox(height: 24),
      _SkeletonCard(height: 200), // Weekly chart
      const SizedBox(height: 24),
      _SkeletonCard(height: 140), // Selected apps
      const SizedBox(height: 24),
      _SkeletonCard(height: 100), // Quick actions
      const SizedBox(height: 120),
    ];
  }

  String _getAppNameForPackage(String package) {
    // Return the actual app name if we have it, otherwise fall back to formatted package name
    if (_packageNameToAppName.containsKey(package)) {
      return _packageNameToAppName[package] ?? _formatPackageName(package);
    }
    return _formatPackageName(package);
  }

  String _formatPackageName(String package) {
    if (package.isEmpty) return package;
    final parts = package.split('.');
    final last = parts.isNotEmpty ? parts.last : package;
    if (last.length <= 1) return package;
    return last.splitMapJoin(
      RegExp(r'[A-Za-z0-9]+'),
      onMatch: (m) {
        final word = m.group(0)!;
        if (word.isEmpty) return word;
        return '${word[0].toUpperCase()}${word.substring(1)}';
      },
      onNonMatch: (s) => ' ',
    ).trim();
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
    // Dynamically calculate font size based on value length
    double valueFontSize = 32;
    if (value.length > 3) {
      valueFontSize = 28;
    }
    if (value.length > 4) {
      valueFontSize = 24;
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTheme.radius3xl),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradientColors
              .map((color) => color.withOpacity(0.6))
              .toList(),
        ),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: Colors.white),
          ),
          const SizedBox(height: 16),
          // Dynamically sized value
          Text(
            value,
            style: AppTheme.heading3.copyWith(
              fontSize: valueFontSize,
              letterSpacing: -0.5,
            ),
            maxLines: 2,
            overflow: TextOverflow.visible,
          ),
          const SizedBox(height: 6),
          // Dynamically sized label
          Text(
            label,
            style: AppTheme.bodySmall.copyWith(
              color: Colors.white.withOpacity(0.7),
              fontSize: 13,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  const _QuickActionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppTheme.radius3xl),
      child: Ink(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppTheme.radius3xl),
          color: Colors.white.withOpacity(0.05),
          border: Border.all(color: Colors.white.withOpacity(0.08)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.12),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, color: Colors.white),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTheme.heading4.copyWith(fontSize: 20),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: AppTheme.bodySmall.copyWith(
                      color: AppTheme.textGray500,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.white),
          ],
        ),
      ),
    );
  }
}

class _AnimatedNebula extends StatefulWidget {
  @override
  State<_AnimatedNebula> createState() => _AnimatedNebulaState();
}

class _AnimatedNebulaState extends State<_AnimatedNebula>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 24),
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
              top: -120 + 60 * _controller.value,
              left: -80,
              child: _blurCircle(const Color(0xFF6A4CFF), 280),
            ),
            Positioned(
              bottom: -160 + 80 * (1 - _controller.value),
              right: -120,
              child: _blurCircle(const Color(0xFF00C2FF), 340),
            ),
          ],
        );
      },
    );
  }

  Widget _blurCircle(Color color, double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withOpacity(0.25),
      ),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 120, sigmaY: 120),
        child: const SizedBox.expand(),
      ),
    );
  }
}

// Skeleton loading components
class _SkeletonCard extends StatefulWidget {
  final double height;
  final double? width;
  final BorderRadius? borderRadius;

  const _SkeletonCard({
    required this.height,
    this.width,
    this.borderRadius,
  });

  @override
  State<_SkeletonCard> createState() => _SkeletonCardState();
}

class _SkeletonCardState extends State<_SkeletonCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    )..repeat();
    _animation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Container(
          height: widget.height,
          width: widget.width,
          decoration: BoxDecoration(
            borderRadius: widget.borderRadius ?? BorderRadius.circular(AppTheme.radius3xl),
            gradient: LinearGradient(
              begin: Alignment(-1.0 - _animation.value, 0.0),
              end: Alignment(1.0 - _animation.value, 0.0),
              colors: [
                Colors.white.withOpacity(0.05),
                Colors.white.withOpacity(0.15),
                Colors.white.withOpacity(0.05),
              ],
              stops: const [0.0, 0.5, 1.0],
            ),
          ),
        );
      },
    );
  }
}

class _SkeletonLine extends StatefulWidget {
  final double width;
  final double height;
  final BorderRadius? borderRadius;

  const _SkeletonLine({
    required this.width,
    required this.height,
    this.borderRadius,
  });

  @override
  State<_SkeletonLine> createState() => _SkeletonLineState();
}

class _SkeletonLineState extends State<_SkeletonLine>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    )..repeat();
    _animation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: widget.borderRadius ?? BorderRadius.circular(8),
            gradient: LinearGradient(
              begin: Alignment(-1.0 - _animation.value, 0.0),
              end: Alignment(1.0 - _animation.value, 0.0),
              colors: [
                Colors.white.withOpacity(0.08),
                Colors.white.withOpacity(0.20),
                Colors.white.withOpacity(0.08),
              ],
              stops: const [0.0, 0.5, 1.0],
            ),
          ),
        );
      },
    );
  }
}

// Optimized dashboard section with smooth single-controller animations
class _OptimizedDashboardSection extends StatefulWidget {
  final int delay;
  final Widget child;

  const _OptimizedDashboardSection({
    required this.delay,
    required this.child,
  });

  @override
  State<_OptimizedDashboardSection> createState() => _OptimizedDashboardSectionState();
}

class _OptimizedDashboardSectionState extends State<_OptimizedDashboardSection>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _opacity;
  late Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _opacity = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 1.0, curve: Curves.easeOut),
    ));

    _slide = Tween<Offset>(
      begin: const Offset(0.0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 1.0, curve: Curves.easeOut),
    ));

    // Start animation after delay
    Future.delayed(Duration(milliseconds: widget.delay), () {
      if (mounted) {
        _controller.forward();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Opacity(
            opacity: _opacity.value,
            child: SlideTransition(
              position: _slide,
              child: widget.child,
            ),
          );
        },
      ),
    );
  }
}
