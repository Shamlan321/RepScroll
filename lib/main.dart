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
import 'screens/onboarding/onboarding_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/exercise_screen.dart';
import 'screens/block_overlay_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/app_selection_screen.dart';
import 'screens/stats_screen.dart';

// Models & Providers
import 'providers/settings_provider.dart';
import 'providers/onboarding_provider.dart';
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
      channelId: 'fitscroll_monitor', // Keep ID for backward compatibility or update if clean install
      channelName: 'RepScroll Monitor',
      channelDescription: 'Keeps RepScroll running to track Instagram usage',
      channelImportance: NotificationChannelImportance.HIGH,
      priority: NotificationPriority.HIGH,
      iconData: const NotificationIconData(
        resType: ResourceType.drawable,
        resPrefix: ResourcePrefix.ic,
        name: 'ic_notification_icon',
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
  const MethodChannel overlayChannel = MethodChannel('com.repscroll.fun/overlay');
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
  const MethodChannel navigationChannel = MethodChannel('com.repscroll.fun/navigation');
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
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => SettingsProvider()),
        ChangeNotifierProvider(create: (_) => OnboardingProvider()),
      ],
      child: MaterialApp(
        navigatorKey: navigatorKey,
        title: 'RepScroll',
        theme: AppTheme.darkTheme,
        home: const _AuthWrapper(),
        routes: {
          '/onboarding': (context) => const OnboardingScreen(),
          '/dashboard': (context) => const DashboardScreen(),
          '/exercise': (context) => const ExerciseScreen(),
          '/settings': (context) => const SettingsScreen(),
          '/app-selection': (context) => const AppSelectionScreen(),
          '/stats': (context) => const StatsScreen(),
          '/block': (context) => const BlockOverlayScreen(),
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

class _AuthWrapper extends StatelessWidget {
  const _AuthWrapper();

  @override
  Widget build(BuildContext context) {
    return Consumer<OnboardingProvider>(
      builder: (context, onboarding, _) {
        if (onboarding.isLoading) {
          return const SplashScreen();
        }
        return onboarding.isOnboardingComplete 
            ? const DashboardScreen() 
            : const OnboardingScreen();
      },
    );
  }
}
