import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/settings_provider.dart';
import '../services/time_bank_manager.dart';
import '../services/stats_service.dart';
import '../services/permission_service.dart';
import '../services/blocked_apps_service.dart';
import '../theme/app_theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  double _dailyLimit = 1.0;
  double _exchangeRate = 2.0;
  int _timeRemaining = 0;
  int _pushupsToday = 0;
  int _timeEarned = 0;
  int _timeUsed = 0;
  Map<String, bool> _permissions = {};
  bool _loading = true;
  int _blockedAppsCount = 0;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final dailyLimit = await TimeBankManager.getDailyLimitMinutes();
    final exchangeRate = await TimeBankManager.getPushupMinutesPerRep();
    final balanceSeconds = await TimeBankManager.getBalanceSeconds();
    final pushups = await StatsService.getTodayPushups();
    final earned = await StatsService.getTodayTimeEarned();
    final used = await StatsService.getTodayTimeUsed();
    final permSummary = await PermissionService.statusSummary();
    final blockedApps = await BlockedAppsService.getBlockedApps();

    setState(() {
      _dailyLimit = dailyLimit.toDouble();
      _exchangeRate = exchangeRate;
      _timeRemaining = balanceSeconds ~/ 60;
      _pushupsToday = pushups;
      _timeEarned = earned;
      _timeUsed = used;
      _permissions = permSummary;
      _blockedAppsCount = blockedApps.length;
      _loading = false;
    });
  }

  Future<void> _saveDailyLimit() async {
    final provider = Provider.of<SettingsProvider>(context, listen: false);
    // Save the daily limit and reset balance to the new limit
    await provider.setDailyLimitMinutes(_dailyLimit.round(), resetBalance: true);
    // Reload settings to reflect the change
    await _loadSettings();
  }


  Future<void> _resetStats() async {
    // Show confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.cardBackground,
        title: Text(
          'Reset Stats',
          style: AppTheme.heading4,
        ),
        content: Text(
          'Are you sure you want to reset today\'s statistics?',
          style: AppTheme.bodySmall,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'Cancel',
              style: AppTheme.bodySmall.copyWith(color: AppTheme.textGray400),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              'Reset',
              style: AppTheme.bodySmall.copyWith(color: AppTheme.dangerRed),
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
            backgroundColor: AppTheme.cardBackground,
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
    if (_loading) {
      return Scaffold(
        backgroundColor: AppTheme.primaryBackground,
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.primaryBackground,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.spacing6,
            vertical: AppTheme.spacing12,
          ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
              // Header
              Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back, color: AppTheme.textWhite),
                  ),
                  Text(
                    'Settings',
                    style: AppTheme.heading3,
                  ),
                ],
              ),
              const SizedBox(height: AppTheme.spacing8),
              // Scrollable content
              Expanded(
                child: ListView(
                  children: [
                    // Blocked Apps Section
                    _SectionHeader('Blocked Apps'),
                    const SizedBox(height: AppTheme.spacing4),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: AppTheme.cardDecoration,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Manage Blocked Apps',
                                style: AppTheme.bodySmall.copyWith(
                                  color: AppTheme.textWhite,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              if (_blockedAppsCount > 0)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppTheme.spacing3,
                                    vertical: AppTheme.spacing1,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppTheme.primaryAccent,
                                    borderRadius: BorderRadius.circular(AppTheme.radius2xl),
                                  ),
                                  child: Text(
                                    '$_blockedAppsCount selected',
                                    style: AppTheme.labelSmall.copyWith(
                                      color: AppTheme.textBlack,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: AppTheme.spacing3),
                          Text(
                            'Select which apps should be restricted. All selected apps share the same time limit.',
                            style: AppTheme.labelSmall,
                          ),
                          const SizedBox(height: AppTheme.spacing4),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: () async {
                                await Navigator.of(context).pushNamed('/app-selection');
                                // Reload settings to update blocked apps count
                                await _loadSettings();
                              },
                              icon: const Icon(Icons.apps, color: AppTheme.primaryAccent),
                              label: Text(
                                'Select Apps',
                                style: AppTheme.bodySmall.copyWith(
                                  color: AppTheme.primaryAccent,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              style: AppTheme.outlineButtonStyle.copyWith(
                                side: WidgetStateProperty.all(
                                  const BorderSide(color: AppTheme.primaryAccent),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacing8),
                    // Time Settings Section
                    _SectionHeader('Time Settings'),
                    const SizedBox(height: AppTheme.spacing4),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: AppTheme.cardDecoration,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Daily Limit',
                            style: AppTheme.bodySmall.copyWith(
                              color: AppTheme.textWhite,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: AppTheme.spacing2),
                          Slider(
                            value: _dailyLimit,
                            min: 0,
                            max: 180,
                            divisions: 36,
                            activeColor: AppTheme.primaryAccent,
                            inactiveColor: AppTheme.cardBackground,
                            onChanged: (value) {
                              setState(() {
                                _dailyLimit = value;
                              });
                              _saveDailyLimit();
                            },
                          ),
                          Text(
                            '${_dailyLimit.round()} minutes',
                            style: AppTheme.bodySmall.copyWith(
                              color: AppTheme.primaryAccent,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const Divider(
                            color: AppTheme.secondaryBackground,
                            thickness: 1,
                            height: AppTheme.spacing4,
                          ),
                          Text(
                            'Exchange Rate',
                            style: AppTheme.bodySmall.copyWith(
                              color: AppTheme.textWhite,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: AppTheme.spacing2),
                          Text(
                            '1 pushup = ${_exchangeRate.toStringAsFixed(1)} minutes',
                            style: AppTheme.bodySmall.copyWith(
                              color: AppTheme.primaryAccent,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacing8),
                    // Statistics Section
                    _SectionHeader('Statistics'),
                    const SizedBox(height: AppTheme.spacing4),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: AppTheme.cardDecoration,
                      child: Column(
                        children: [
                          _StatRow('Time Remaining', '${_timeRemaining}m'),
                          const SizedBox(height: AppTheme.spacing3),
                          _StatRow('Pushups Today', _pushupsToday.toString()),
                          const SizedBox(height: AppTheme.spacing3),
                          _StatRow('Time Earned', '${_timeEarned}m'),
                          const SizedBox(height: AppTheme.spacing3),
                          _StatRow('Time Used', '${_timeUsed}m'),
                          const SizedBox(height: AppTheme.spacing2),
            SizedBox(
              width: double.infinity,
                            child: OutlinedButton(
                              onPressed: _resetStats,
                              style: AppTheme.outlineButtonStyle.copyWith(
                                side: WidgetStateProperty.all(
                                  const BorderSide(color: AppTheme.borderGray),
                                ),
                              ),
                              child: Text(
                                'Reset Stats',
                                style: AppTheme.bodySmall.copyWith(
                                  color: AppTheme.textGray400,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacing8),
                    // Permissions Section
                    _SectionHeader('Permissions'),
                    const SizedBox(height: AppTheme.spacing4),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: AppTheme.cardDecoration,
                      child: Column(
                        children: [
                          _PermissionRow('Camera Access', _permissions['camera'] ?? false),
                          const SizedBox(height: AppTheme.spacing3),
                          _PermissionRow('Display Over Apps', _permissions['overlay'] ?? false),
                          const SizedBox(height: AppTheme.spacing3),
                          _PermissionRow('Usage Access', _permissions['usage_access'] ?? false),
                          const SizedBox(height: AppTheme.spacing3),
                          _PermissionRow('Notifications', _permissions['notification'] ?? false),
                          const SizedBox(height: AppTheme.spacing3),
                          _PermissionRow('Background Running', true),
                          const SizedBox(height: AppTheme.spacing2),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton(
                              onPressed: _recheckPermissions,
                              style: AppTheme.outlineButtonStyle.copyWith(
                                side: WidgetStateProperty.all(
                                  const BorderSide(color: AppTheme.primaryAccent),
                                ),
                              ),
                              child: Text(
                                'Recheck Permissions',
                                style: AppTheme.bodySmall.copyWith(
                                  color: AppTheme.primaryAccent,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacing8),
                    // About Section
                    _SectionHeader('About'),
                    const SizedBox(height: AppTheme.spacing4),
            Container(
                      padding: const EdgeInsets.all(20),
                      decoration: AppTheme.cardDecoration,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                          Text(
                            'Version 1.0.0',
                            style: AppTheme.labelSmall,
                          ),
                          const SizedBox(height: AppTheme.spacing3),
                          Row(
                            children: [
                              TextButton(
                                onPressed: () {
                                  // Terms of Service
                                },
                                child: Text(
                                  'Terms of Service',
                                  style: AppTheme.bodySmall.copyWith(
                                    color: AppTheme.primaryAccent,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              TextButton(
                                onPressed: () {
                                  // Privacy Policy
                                },
                                child: Text(
                                  'Privacy Policy',
                                  style: AppTheme.bodySmall.copyWith(
                                    color: AppTheme.primaryAccent,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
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

class _SectionHeader extends StatelessWidget {
  final String title;

  const _SectionHeader(this.title);

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: AppTheme.bodyMedium.copyWith(
        color: AppTheme.textGray400,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  final String label;
  final String value;

  const _StatRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: AppTheme.labelSmall,
        ),
        Text(
          value,
          style: AppTheme.bodySmall.copyWith(
            color: AppTheme.textWhite,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _PermissionRow extends StatelessWidget {
  final String name;
  final bool granted;

  const _PermissionRow(this.name, this.granted);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          name,
          style: AppTheme.bodySmall.copyWith(
            color: AppTheme.textWhite,
            fontWeight: FontWeight.w600,
          ),
        ),
        Container(
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: AppTheme.successGreen,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.check,
            size: 12,
            color: AppTheme.textBlack,
          ),
        ),
      ],
    );
  }
}
