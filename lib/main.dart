import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'services/time_bank_manager.dart';
import 'services/notification_service.dart';
import 'services/app_usage_monitor.dart';
import 'services/stats_service.dart';
import 'widgets/circular_progress_ring.dart';
import 'screens/splash_screen.dart';
import 'screens/onboarding/welcome_screen.dart';
import 'screens/onboarding/permissions_screen.dart';
import 'screens/onboarding/setup_screen.dart';
import 'screens/exercise_screen.dart';
import 'screens/block_overlay_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/app_selection_screen.dart';
import 'screens/stats_screen.dart';
import 'providers/settings_provider.dart';
import 'theme/app_theme.dart';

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
  
  await TimeBankManager.initialize();
  await NotificationService.initialize();
  await AppUsageMonitor.start();

  // Set up method channel for navigation from overlay
  const MethodChannel overlayChannel = MethodChannel('com.fitscroll.app/overlay');
  overlayChannel.setMethodCallHandler((call) async {
    print('[Main] Method call received: ${call.method}');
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
  const _DashboardPage({super.key});

  @override
  State<_DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<_DashboardPage> with WidgetsBindingObserver {
  int _balanceSeconds = 0;
  int _todayPushups = 0;
  int _todayTimeEarned = 0;
  int _dailyLimitMinutes = 1;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadData();
    TimeBankManager.balanceStream.listen((seconds) {
      setState(() {
        _balanceSeconds = seconds;
      });
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Refresh data when app resumes
      _loadData();
    }
  }

  Future<void> _loadData() async {
    try {
      final seconds = await TimeBankManager.getBalanceSeconds();
      final limit = await TimeBankManager.getDailyLimitMinutes();
      final pushups = await StatsService.getTodayPushups();
      final timeEarned = await StatsService.getTodayTimeEarned();
      
      if (!mounted) return;
      setState(() {
        _balanceSeconds = seconds;
        _dailyLimitMinutes = limit;
        _todayPushups = pushups;
        _todayTimeEarned = timeEarned;
      });
    } catch (e) {
      print('[Dashboard] Error loading data: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final balanceMinutes = _balanceSeconds ~/ 60;
    
    return Scaffold(
      backgroundColor: AppTheme.primaryBackground,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.spacing6,
            vertical: AppTheme.spacing12,
          ),
          child: Column(
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    onPressed: () {
                      // Menu action - could navigate to stats
                      Navigator.of(context).pushNamed('/stats');
                    },
                    icon: const Icon(Icons.menu, color: AppTheme.textWhite),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pushNamed('/settings'),
                    icon: const Icon(Icons.settings, color: AppTheme.textWhite),
                  ),
                ],
              ),
              const SizedBox(height: AppTheme.spacing12),
              // Circular Progress Ring
              CircularProgressRing(
                currentMinutes: balanceMinutes,
                totalMinutes: _dailyLimitMinutes,
              ),
              const SizedBox(height: AppTheme.spacing12),
              // Stats Cards
              Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      icon: Icons.fitness_center,
                      iconColor: AppTheme.primaryAccent,
                      value: _todayPushups.toString(),
                      label: 'Pushups',
                    ),
                  ),
                  const SizedBox(width: AppTheme.spacing4),
                  Expanded(
                    child: _StatCard(
                      icon: Icons.timer,
                      iconColor: AppTheme.successGreen,
                      value: '${_todayTimeEarned}m',
                      label: 'Earned',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTheme.spacing8),
              // CTA Button
              SizedBox(
                width: double.infinity,
                height: 64,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    await Navigator.of(context).pushNamed('/exercise');
                    // Refresh data when returning from exercise screen
                    _loadData();
                  },
                  icon: const Icon(Icons.fitness_center, size: 24),
                  label: Text(
                    'DO PUSHUPS NOW',
                    style: AppTheme.labelLarge.copyWith(fontSize: 18),
                  ),
                  style: AppTheme.primaryButtonStyleLarge,
                ),
              ),
              const SizedBox(height: AppTheme.spacing6),
              // Status Badge
              Container(
                padding: const EdgeInsets.all(AppTheme.spacing4),
                decoration: AppTheme.successBadgeDecoration,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: AppTheme.successGreen,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.check,
                        size: 16,
                        color: AppTheme.textBlack,
                      ),
                    ),
                    const SizedBox(width: AppTheme.spacing3),
                    Text(
                      balanceMinutes > 0
                          ? 'Instagram Available (${balanceMinutes} mins left)'
                          : 'Instagram Blocked (Do pushups!)',
                      style: AppTheme.bodySmall.copyWith(
                        color: AppTheme.successGreen,
                        fontWeight: FontWeight.w700,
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

class _StatCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String value;
  final String label;

  const _StatCard({
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20), // spacing5
      decoration: AppTheme.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(AppTheme.radiusXl),
            ),
            child: Icon(icon, size: 20, color: iconColor),
          ),
          const SizedBox(height: AppTheme.spacing3),
          Text(
            value,
            style: AppTheme.heading4.copyWith(fontSize: 36),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: AppTheme.labelSmall,
          ),
        ],
      ),
    );
  }
}
