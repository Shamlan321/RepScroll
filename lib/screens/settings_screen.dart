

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
    debugPrint('[Settings] initState called');
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      debugPrint('[Settings] First frame rendered');
    _loadSettings();
    });
  }

  Future<void> _loadSettings() async {
    debugPrint('[Settings] Loading settings...');
    if (!mounted) return;
    setState(() {
      _loading = true;
      _errorMessage = null;
    });
    try {
      await StatsService.ensureDailyStatsUpToDate();
      
      final settings =
          Provider.of<SettingsProvider>(context, listen: false);
      await settings.load();

      final results = await Future.wait([
        TimeBankManager.getDailyLimitMinutes(),
        TimeBankManager.getBalanceSeconds(),
        StatsService.getTodayPushups(),
        StatsService.getTodayTimeEarned(),
        StatsService.getTodayTimeUsed(),
        PermissionService.statusSummary(),
        BlockedAppsService.getBlockedApps(),
      ]);

      if (!mounted) {
        debugPrint('[Settings] Widget unmounted before setState');
        return;
      }
      
      debugPrint('[Settings] About to call setState with loaded data');
      if (!mounted) {
        debugPrint('[Settings] Widget unmounted, skipping setState');
        return;
      }
      setState(() {
        _dailyLimit = (results[0] as int).toDouble();
        _exchangeRate = settings.pushupMinutesPerRep;
        _timeRemaining = ((results[1] as int) / 60).floor();
        _pushupsToday = results[2] as int;
        _timeEarnedToday = results[3] as int;
        _timeUsedToday = results[4] as int;
        _permissions = results[5] as Map<String, bool>;
        final blockedApps = results[6] as List<String>;
        _blockedAppsCount = blockedApps.length;
        _resetTime = settings.dailyResetTime;
        _pushNotificationsEnabled = settings.pushNotificationsEnabled;
        _dailyRemindersEnabled = settings.dailyRemindersEnabled;
        _streakAlertsEnabled = settings.streakAlertsEnabled;
        _loading = false;
      });
      debugPrint('[Settings] Settings loaded successfully, _loading: false');
      // Ensure frame is scheduled
      WidgetsBinding.instance.addPostFrameCallback((_) {
        debugPrint('[Settings] Post-frame callback after setState');
      });
    } catch (e, stackTrace) {
      debugPrint('[Settings] Error while loading settings: $e');
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted) return;
      setState(() {
        _loading = false;
        _errorMessage = 'Failed to load settings. Pull to retry.';
      });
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
    debugPrint('[Settings] build() called - loading: $_loading, error: $_errorMessage');

    Widget content;
    if (_loading) {
      debugPrint('[Settings] Showing loading indicator');
      content = const Center(
        child: CircularProgressIndicator(),
      );
    } else if (_errorMessage != null) {
      debugPrint('[Settings] Showing error state: $_errorMessage');
      content = _ErrorState(
        message: _errorMessage!,
        onRetry: _loadSettings,
      );
    } else {
      debugPrint('[Settings] Building content widgets');
      content = RefreshIndicator(
        onRefresh: _loadSettings,
        child: ListView(
          padding: const EdgeInsets.all(8.0),
          children: [
            _buildHeader(context),
            _buildPushupRatioSection(),
            _buildDailyLimitSection(),
            _buildNotificationsSection(),
            _buildBlockedAppsSection(context),
            _buildStatsSummarySection(),
            _buildPermissionsSection(),
            _buildAboutSection(),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: content,
    );
  }

  Widget _buildHeader(BuildContext context) {
    return const SizedBox.shrink();
  }

  Widget _buildPushupRatioSection() {
    return Card(
      child: ListTile(
        title: const Text('Pushup to Time Ratio'),
        subtitle: Text('1 pushup = ${_exchangeRate.toStringAsFixed(1)} min'),
        trailing: DropdownButton<double>(
          value: _exchangeRate,
          items: [1.0, 2.0, 3.0, 4.0, 5.0].map((double value) {
            return DropdownMenuItem<double>(
              value: value,
              child: Text(value.toStringAsFixed(1)),
            );
          }).toList(),
          onChanged: (double? newValue) {
            if (newValue != null) {
              _onRatioSelected(newValue);
            }
          },
        ),
      ),
    );
  }

  Widget _buildDailyLimitSection() {
    return Card(
        child: Column(
          children: [
          ListTile(
            title: const Text('Daily Time Limit'),
            subtitle: Text('${_dailyLimit.round()} minutes'),
          ),
          Slider(
            value: _dailyLimit.clamp(15, 240),
            min: 15,
            max: 240,
            divisions: 15,
            label: '${_dailyLimit.round()} min',
            onChanged: (value) => setState(() => _dailyLimit = value),
            onChangeEnd: _onDailyLimitChanged,
          ),
          ListTile(
            title: const Text('Daily Reset Time'),
            subtitle: Text('Controls when your balance refills each day.'),
            trailing: OutlinedButton(
              onPressed: _onResetTimeTap,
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
    return Card(
      child: ListTile(
        title: const Text('Blocked Apps'),
        subtitle: Text('$_blockedAppsCount selected'),
        trailing: ElevatedButton(
          onPressed: () async {
            await Navigator.of(context).pushNamed('/app-selection');
            await _loadSettings();
          },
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
                title: Text(item.label),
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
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
          Text(label),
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
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: onRetry,
              child: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}