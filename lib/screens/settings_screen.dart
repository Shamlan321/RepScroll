

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/settings_provider.dart';
import '../services/blocked_apps_service.dart';
import '../services/permission_service.dart';
import '../services/stats_service.dart';
import '../services/time_bank_manager.dart';
import '../theme/app_theme.dart';


class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _loading = true;
  double _dailyLimit = 60;
  double _exchangeRate = 3.0;
  int _blockedAppsCount = 0;
  int _timeRemaining = 0;
  int _pushupsToday = 0;
  int _timeEarnedToday = 0;
  int _timeUsedToday = 0;
  Map<String, bool> _permissions = {};
  TimeOfDay _resetTime = const TimeOfDay(hour: 0, minute: 0);
  bool _pushNotificationsEnabled = true;
  bool _dailyRemindersEnabled = true;
  bool _streakAlertsEnabled = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    // Load settings immediately without waiting for first frame
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    if (!mounted) return;

    setState(() {
      _loading = true;
      _errorMessage = null;
    });

    try {
      final settings = Provider.of<SettingsProvider>(context, listen: false);
      final startTime = DateTime.now();

      // Load critical settings first (UI critical)
      await settings.load(); // This is critical and must complete first

      // Parallel load of core data (user will see basic interface immediately)
      await StatsService.ensureDailyStatsUpToDate(); // Ensure data accuracy first

      final coreFutures = await Future.wait([
        TimeBankManager.getDailyLimitMinutes(),
        TimeBankManager.getBalanceSeconds(),
      ]);

      // Load secondary stats data (can be delayed slightly)
      final statsFutures = Future.wait([
        StatsService.getTodayPushups(),
        StatsService.getTodayTimeEarned(),
        StatsService.getTodayTimeUsed(),
      ]);

      // Load non-critical data in background (won't block UI)
      final backgroundFutures = Future.wait([
        PermissionService.statusSummary(),
        BlockedAppsService.getBlockedApps(),
      ]);

      // Update core UI immediately
      if (!mounted) return;
      setState(() {
        _dailyLimit = coreFutures[0].toDouble();
        _timeRemaining = (coreFutures[1] / 60).floor();
        _exchangeRate = settings.pushupMinutesPerRep;
        _resetTime = settings.dailyResetTime;
        _pushNotificationsEnabled = settings.pushNotificationsEnabled;
        _dailyRemindersEnabled = settings.dailyRemindersEnabled;
        _streakAlertsEnabled = settings.streakAlertsEnabled;
      });

      // Update UI progressively as data becomes available
      // This gives better user perception of speed
      try {
        final statsResults = await statsFutures;
        if (mounted) {
          setState(() {
            _pushupsToday = statsResults[0];
            _timeEarnedToday = statsResults[1];
            _timeUsedToday = statsResults[2];
          });
        }

        // Background data loads independently
        final backgroundResults = await backgroundFutures;
        if (mounted) {
          setState(() {
            _permissions = backgroundResults[0] as Map<String, bool>;
            _blockedAppsCount = (backgroundResults[1] as List<String>).length;
          });
        }
      } catch (statsError) {
        // Non-critical stats failed, but core settings can still show
        debugPrint('[Settings] Stats loading failed, but core settings loaded: $statsError');
      }

      // Mark as fully loaded only after core data is complete
      if (mounted) {
        setState(() => _loading = false);
      }

      final loadTime = DateTime.now().difference(startTime);
      debugPrint('[Settings] Load time: ${loadTime.inMilliseconds}ms');

    } catch (e) {
      debugPrint('[Settings] Critical error loading settings: $e');
      if (mounted) {
        setState(() {
          _loading = false;
          _errorMessage = 'Failed to load settings. Pull to retry.';
        });
      }
    }
  }

  Future<void> _onRatioSelected(double minutes) async {
    final provider = Provider.of<SettingsProvider>(context, listen: false);
    await provider.setPushupMinutesPerRep(minutes);
    await _loadSettings();
  }

  Future<void> _onDailyLimitChanged(double value) async {
    setState(() => _dailyLimit = value);
    final provider = Provider.of<SettingsProvider>(context, listen: false);
    await provider.setDailyLimitMinutes(value.round(), resetBalance: true);
    await _loadSettings();
  }

  Future<void> _onResetTimeTap() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _resetTime,
      helpText: 'Choose daily reset time',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppTheme.primaryAccent,
              surface: AppTheme.secondaryBackground,
              onSurface: Colors.white,
            ),
            dialogBackgroundColor: AppTheme.primaryBackground,
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      final provider =
          Provider.of<SettingsProvider>(context, listen: false);
      await provider.setDailyResetTime(picked);
      await _loadSettings();
    }
  }

  Future<void> _resetTodayStats() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.secondaryBackground,
        title: Text(
          'Reset Today\'s Stats?',
          style: AppTheme.heading4,
        ),
        content: Text(
          'This will clear today\'s pushups, time earned, and time used.',
          style: AppTheme.bodySmall,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Reset',
              style: AppTheme.bodySmall
                  .copyWith(color: AppTheme.dangerRed),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await StatsService.resetTodayStats();
      await _loadSettings();
      if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Stats reset successfully',
              style: AppTheme.bodySmall,
            ),
            backgroundColor: AppTheme.secondaryBackground,
          ),
        );
      }
    }
  }

  Future<void> _recheckPermissions() async {
    await PermissionService.ensureAllRequired();
    await _loadSettings();
  }



  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Settings'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.white,
      ),
      body: _loading
          ? const _LoadingState()
          : _errorMessage != null
              ? _ErrorState(
                  message: _errorMessage!,
                  onRetry: _loadSettings,
                )
              : RefreshIndicator(
                  onRefresh: _loadSettings,
                  color: AppTheme.primaryAccent,
                  child: _buildContent(),
                ),
    );
  }
  
  Widget _buildContent() {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      children: [
        _buildPushupRatioSection(),
        const SizedBox(height: 12),
        _buildDailyLimitSection(),
        const SizedBox(height: 12),
        _buildNotificationsSection(),
        const SizedBox(height: 12),
        _buildBlockedAppsSection(context),
        const SizedBox(height: 12),
        _buildStatsSummarySection(),
        const SizedBox(height: 12),
        _buildPermissionsSection(),
        const SizedBox(height: 12),
        _buildAboutSection(),
        const SizedBox(height: 100), // Bottom padding
      ],
    );
  }


  Widget _buildPushupRatioSection() {
    return _SettingsCard(
      title: 'Pushup to Time Ratio',
      child: Column(
        children: [
          ListTile(
            title: const Text('Exchange Rate', style: TextStyle(color: Colors.white)),
            subtitle: Text(
              '1 pushup = ${_exchangeRate.toStringAsFixed(1)} min',
              style: TextStyle(color: AppTheme.textGray400),
            ),
            trailing: DropdownButton<double>(
              value: _exchangeRate,
              dropdownColor: AppTheme.secondaryBackground,
              style: const TextStyle(color: Colors.white),
              items: [1.0, 2.0, 3.0, 4.0, 5.0].map((double value) {
                return DropdownMenuItem<double>(
                  value: value,
                  child: Text('${value.toStringAsFixed(1)} min'),
                );
              }).toList(),
              onChanged: (double? newValue) {
                if (newValue != null) {
                  _onRatioSelected(newValue);
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDailyLimitSection() {
    return _SettingsCard(
      title: 'Daily Time Limit',
      child: Column(
        children: [
          ListTile(
            title: const Text('Time Allowance', style: TextStyle(color: Colors.white)),
            subtitle: Text(
              '${_dailyLimit.round()} minutes per day',
              style: TextStyle(color: AppTheme.textGray400),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Slider(
              value: _dailyLimit.clamp(15, 240),
              min: 15,
              max: 240,
              divisions: 15,
              label: '${_dailyLimit.round()} min',
              activeColor: AppTheme.primaryAccent,
              inactiveColor: Colors.white.withOpacity(0.3),
              onChanged: (value) => setState(() => _dailyLimit = value),
              onChangeEnd: _onDailyLimitChanged,
            ),
          ),
          ListTile(
            title: const Text('Daily Reset Time', style: TextStyle(color: Colors.white)),
            subtitle: Text(
              'When your balance refills each day',
              style: TextStyle(color: AppTheme.textGray400),
            ),
            trailing: OutlinedButton(
              onPressed: _onResetTimeTap,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.primaryAccent,
                side: BorderSide(color: AppTheme.primaryAccent),
              ),
              child: Text(_resetTime.format(context)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationsSection() {
    final provider = Provider.of<SettingsProvider>(context, listen: false);
    return Card(
      child: Column(
        children: [
          ListTile(
            title: const Text('Motivation & Alerts'),
          ),
          _SwitchTile(
            title: 'Push notifications',
            subtitle: 'Stay updated on progress and reminders.',
            value: _pushNotificationsEnabled,
            onChanged: (value) async {
              await provider.setPushNotificationsEnabled(value);
              setState(() => _pushNotificationsEnabled = value);
            },
          ),
          _SwitchTile(
            title: 'Daily reminders',
            subtitle: 'Get a nudge to earn your scroll time.',
            value: _dailyRemindersEnabled,
            onChanged: (value) async {
              await provider.setDailyRemindersEnabled(value);
              setState(() => _dailyRemindersEnabled = value);
            },
          ),
          _SwitchTile(
            title: 'Streak alerts',
            subtitle: 'Protect your streak with gentle reminders.',
            value: _streakAlertsEnabled,
            onChanged: (value) async {
              await provider.setStreakAlertsEnabled(value);
              setState(() => _streakAlertsEnabled = value);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildBlockedAppsSection(BuildContext context) {
    return _SettingsCard(
      title: 'Blocked Apps',
      child: ListTile(
        title: const Text('Selected Apps', style: TextStyle(color: Colors.white)),
        subtitle: Text(
          '$_blockedAppsCount apps will be restricted',
          style: TextStyle(color: AppTheme.textGray400),
        ),
        trailing: ElevatedButton(
          onPressed: () async {
            await Navigator.of(context).pushNamed('/app-selection');
            await _loadSettings();
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.primaryAccent,
            foregroundColor: Colors.black,
          ),
          child: const Text('Manage'),
        ),
      ),
    );
  }

  Widget _buildStatsSummarySection() {
    return Card(
      child: Column(
        children: [
          ListTile(
            title: const Text('Today\'s Summary'),
            trailing: TextButton(
              onPressed: _resetTodayStats,
              child: const Text('Reset', style: TextStyle(color: Colors.red)),
            ),
          ),
          _DataRow(label: 'Time remaining', value: '${_timeRemaining} min'),
          _DataRow(label: 'Pushups today', value: '$_pushupsToday'),
          _DataRow(label: 'Time earned today', value: '${_timeEarnedToday} min'),
          _DataRow(label: 'Time used today', value: '${_timeUsedToday} min'),
        ],
      ),
    );
  }

  Widget _buildPermissionsSection() {
    final items = [
      _PermissionStatus(
        label: 'Camera access',
        granted: _permissions['camera'] ?? false,
      ),
      _PermissionStatus(
        label: 'Display over other apps',
        granted: _permissions['overlay'] ?? false,
      ),
      _PermissionStatus(
        label: 'Usage access',
        granted: _permissions['usage_access'] ?? false,
      ),
      _PermissionStatus(
        label: 'Notifications',
        granted: _permissions['notification'] ?? false,
      ),
      _PermissionStatus(
        label: 'Accessibility service',
        granted: _permissions['accessibility'] ?? false,
      ),
    ];

    return Card(
      child: Column(
        children: [
          ListTile(
            title: const Text('Permissions'),
            trailing: TextButton(
              onPressed: _recheckPermissions,
              child: const Text('Recheck'),
            ),
          ),
          ...items.map((item) => ListTile(
                leading: Icon(
                  item.granted ? Icons.check_circle : Icons.cancel,
                  color: item.granted ? Colors.green : Colors.red,
                ),
                title: Text(
                  item.label,
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
              )),
        ],
      ),
    );
  }

  Widget _buildAboutSection() {
    return Card(
      child: Column(
        children: [
          const ListTile(
            title: Text('RepScroll · v1.0.0'),
            subtitle: Text('Stay focused, earn your scroll.'),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: LayoutBuilder(
              builder: (context, constraints) {
                return Wrap(
                  alignment: WrapAlignment.spaceEvenly,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    TextButton(
                      onPressed: () {},
                      child: const Text('Help & Support'),
                    ),
                    TextButton(
                      onPressed: () {},
                      child: const Text('Privacy Policy'),
                    ),
                    TextButton(
                      onPressed: () {},
                      child: const Text('Terms of Service'),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _DataRow extends StatelessWidget {
  final String label;
  final String value;

  const _DataRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
          const SizedBox(width: 8),
          Text(value),
        ],
      ),
    );
  }
}

class _SwitchTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _SwitchTile({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      title: Text(title),
      subtitle: Text(subtitle),
      value: value,
      onChanged: onChanged,
    );
  }
}

class _PermissionStatus {
  final String label;
  final bool granted;

  _PermissionStatus({required this.label, required this.granted});
}



// Optimized loading state widget
class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation(AppTheme.primaryAccent),
          ),
          SizedBox(height: 16),
          Text(
            'Loading settings...',
            style: TextStyle(color: Colors.white),
          ),
        ],
      ),
    );
  }
}

// Reusable settings card widget
class _SettingsCard extends StatelessWidget {
  final String title;
  final Widget child;
  final Widget? trailing;

  const _SettingsCard({
    required this.title,
    required this.child,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.secondaryBackground.withOpacity(0.8),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withOpacity(0.1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: AppTheme.heading4.copyWith(fontSize: 18),
                    ),
                  ),
                  if (trailing != null) trailing!,
                ],
              ),
            ),
          child,
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 48),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: onRetry,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryAccent,
              ),
              child: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}
