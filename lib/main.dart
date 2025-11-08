import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'services/time_bank_manager.dart';
import 'services/notification_service.dart';
import 'services/instagram_monitor.dart';
import 'screens/splash_screen.dart';
import 'screens/onboarding/welcome_screen.dart';
import 'screens/onboarding/permissions_screen.dart';
import 'screens/onboarding/setup_screen.dart';
import 'screens/exercise_screen.dart';
import 'screens/block_overlay_screen.dart';
import 'screens/settings_screen.dart';
import 'providers/settings_provider.dart';
import 'utils/constants.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart' as overlay;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await TimeBankManager.initialize();
  await NotificationService.initialize();
  await InstagramMonitor.start();

  // Set up method channel for navigation from overlay
  const MethodChannel navigationChannel = MethodChannel('com.fitscroll.app/navigation');
  navigationChannel.setMethodCallHandler((call) async {
    if (call.method == 'openExercise') {
      // This will be handled by the navigator in MyApp
      _navigateToExercise = true;
    }
  });

  // Listen for data from overlay window
  overlay.FlutterOverlayWindow.overlayListener.listen((data) {
    if (data is Map && data['action'] == 'open_exercise') {
      _navigateToExercise = true;
    }
  });

  runApp(const MyApp());
}

bool _navigateToExercise = false;
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<SettingsProvider>(
      create: (_) => SettingsProvider(),
      child: MaterialApp(
        navigatorKey: navigatorKey,
        title: 'FitScroll',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
          useMaterial3: true,
        ),
        home: const SplashScreen(),
        routes: {
          '/onboarding': (context) => const WelcomeScreen(),
          '/onboarding/permissions': (context) => const PermissionsScreen(),
          '/onboarding/setup': (context) => const SetupScreen(),
          '/exercise': (context) => const ExerciseScreen(),
          '/settings': (context) => const SettingsScreen(),
          '/block': (context) => const BlockOverlayScreen(),
          '/dashboard': (context) => const _DashboardPage(),
        },
        builder: (context, child) {
          // Check if we need to navigate to exercise screen
          if (_navigateToExercise) {
            _navigateToExercise = false;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              navigatorKey.currentState?.pushNamed('/exercise');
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

class _DashboardPageState extends State<_DashboardPage> {
  int _balanceSeconds = 0;

  @override
  void initState() {
    super.initState();
    _loadBalance();
    // Listen to balance changes
    TimeBankManager.balanceStream.listen((seconds) {
      setState(() {
        _balanceSeconds = seconds;
      });
    });
  }

  Future<void> _loadBalance() async {
    final seconds = await TimeBankManager.getBalanceSeconds();
    setState(() {
      _balanceSeconds = seconds;
    });
  }

  Future<void> _addTwoMinutes() async {
    await TimeBankManager.addMinutes(2);
    await _loadBalance();
  }

  Future<void> _resetToDailyLimit() async {
    await TimeBankManager.resetToDailyLimit();
    await _loadBalance();
  }

  @override
  Widget build(BuildContext context) {
    final minutes = _balanceSeconds ~/ 60;
    final seconds = _balanceSeconds % 60;
    final dailyLimitMinutes = context.watch<SettingsProvider>().dailyLimitMinutes;
    final dailyLimitSeconds = dailyLimitMinutes * 60;

    return Scaffold(
      appBar: AppBar(
        title: const Text('FitScroll Dashboard'),
        actions: [
          IconButton(
            onPressed: () => Navigator.of(context).pushNamed('/settings'),
            icon: const Icon(Icons.settings),
            tooltip: 'Settings',
          ),
          IconButton(
            onPressed: () => Navigator.of(context).pushNamed('/exercise'),
            icon: const Icon(Icons.fitness_center),
            tooltip: 'Exercise',
          ),
          IconButton(
            onPressed: () => Navigator.of(context).pushNamed('/block'),
            icon: const Icon(Icons.lock),
            tooltip: 'Block Overlay (test)',
          ),
        ],
      ),
      body: Padding(
        padding: Ui.pagePadding,
        child: Column(
          children: [
            const SizedBox(height: 16),
            Text(
              'Time Remaining Today',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              '$minutes:${seconds.toString().padLeft(2, '0')}',
              style: Theme.of(context).textTheme.displayMedium,
            ),
            const SizedBox(height: 24),
            LinearProgressIndicator(
              value: _progressValue(dailyLimitSeconds),
              minHeight: 8,
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _addTwoMinutes,
                    icon: const Icon(Icons.fitness_center),
                    label: const Text('Earn +2 min'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _resetToDailyLimit,
                    icon: const Icon(Icons.restore),
                    label: const Text('Reset Daily Limit'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const Text(
              'This is a minimal dashboard placeholder. Onboarding, permissions, '
              'exercise screen, and Instagram monitoring will be added next.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  double _progressValue(int dailyLimitSeconds) {
    final clamped = _balanceSeconds.clamp(0, dailyLimitSeconds);
    return dailyLimitSeconds == 0 ? 0 : clamped / dailyLimitSeconds;
  }
}
