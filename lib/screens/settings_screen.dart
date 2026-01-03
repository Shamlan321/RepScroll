import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/settings_provider.dart';
import '../services/blocked_apps_service.dart';
import '../services/permission_service.dart';
import '../services/notification_service.dart';
import '../theme/app_theme.dart';
import '../widgets/design_system/glass_container.dart';
import '../utils/smooth_page_route.dart';
import 'app_selection_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  // Safe defaults for immediate rendering
  double _exchangeRate = 2.0; 
  int _blockedAppsCount = 0;
  Map<String, bool> _permissions = {};
  bool _pushNotificationsEnabled = true;
  bool _dailyRemindersEnabled = true;
  bool _streakAlertsEnabled = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    // 1. Sync with Provider immediately (non-blocking)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final settings = Provider.of<SettingsProvider>(context, listen: false);
      setState(() {
        _exchangeRate = settings.pushupMinutesPerRep;
        _pushNotificationsEnabled = settings.pushNotificationsEnabled;
        _dailyRemindersEnabled = settings.dailyRemindersEnabled;
        _streakAlertsEnabled = settings.streakAlertsEnabled;
      });
      // Trigger background refresh
      settings.load();
    });

    // 2. Fetch async data in background
    try {
      final backgroundFutures = Future.wait([
        PermissionService.statusSummary(),
        BlockedAppsService.getBlockedApps(),
      ]);

      final backgroundResults = await backgroundFutures;
      if (mounted) {
        setState(() {
          _permissions = backgroundResults[0] as Map<String, bool>;
          _blockedAppsCount = (backgroundResults[1] as List<String>).length;
        });
      }
    } catch (e) {
      debugPrint('[Settings] Error loading settings: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    // Listen to changes if they happen while screen is open
    return Consumer<SettingsProvider>(
      builder: (context, settings, _) {
        // Keep local state in sync if provider updates
        if (_pushNotificationsEnabled != settings.pushNotificationsEnabled) {
             _pushNotificationsEnabled = settings.pushNotificationsEnabled;
        }
        
        return Scaffold(
          backgroundColor: AppTheme.background,
          appBar: AppBar(
            title: const Text('Settings'),
            backgroundColor: Colors.transparent,
            elevation: 0,
            centerTitle: true,
          ),
          body: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              _buildSectionHeader('Configuration'),
              GlassContainer(
                padding: const EdgeInsets.all(0),
                child: Column(
                  children: [
                    _buildSettingTile(
                      title: 'Blocked Apps',
                      subtitle: '$_blockedAppsCount apps selected',
                      icon: Icons.block,
                      onTap: () async {
                        await Navigator.push(
                          context,
                          SmoothPageRoute(page: const AppSelectionScreen()),
                        );
                        _loadSettings(); // Refresh on return
                      },
                      trailing: const Icon(Icons.chevron_right, color: AppTheme.textDim),
                    ),
                  ],
                ),
              ),
              
              const SizedBox(height: 32),
              _buildSectionHeader('Notifications'),
              GlassContainer(
                padding: const EdgeInsets.all(0),
                child: Column(
                  children: [
                    _buildSwitchTile(
                      title: 'Daily Reminders',
                      subtitle: 'Get notified to workout',
                      value: _dailyRemindersEnabled,
                      onChanged: (val) async {
                        final provider = Provider.of<SettingsProvider>(context, listen: false);
                        await provider.setDailyRemindersEnabled(val);
                        setState(() => _dailyRemindersEnabled = val);
                        if (val) {
                          await NotificationService.scheduleDailyReminder(hour: 20, minute: 0);
                        } else {
                          await NotificationService.cancelDailyReminder();
                        }
                      },
                    ),
                    const Divider(height: 1, color: Colors.white10),
                    _buildSwitchTile(
                      title: 'Streak Alerts',
                      subtitle: "Don't lose your streak",
                      value: _streakAlertsEnabled,
                      onChanged: (val) async {
                        final provider = Provider.of<SettingsProvider>(context, listen: false);
                        await provider.setStreakAlertsEnabled(val);
                        setState(() => _streakAlertsEnabled = val);
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 32),
              _buildSectionHeader('System'),
              GlassContainer(
                padding: const EdgeInsets.all(0),
                child: Column(
                  children: [
                    _buildPermissionTile('Camera', _permissions['camera'] ?? false),
                    const Divider(height: 1, color: Colors.white10),
                    _buildPermissionTile('Overlay', _permissions['overlay'] ?? false),
                    const Divider(height: 1, color: Colors.white10),
                    _buildPermissionTile('Usage Access', _permissions['usage_access'] ?? false),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16, left: 8),
      child: Text(
        title.toUpperCase(),
        style: AppTheme.labelLarge.copyWith(color: AppTheme.textDim),
      ),
    );
  }

  Widget _buildSettingTile({
    required String title,
    required String subtitle,
    required IconData icon,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: AppTheme.primary.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: AppTheme.primary, size: 20),
      ),
      title: Text(title, style: AppTheme.titleLarge.copyWith(fontSize: 16)),
      subtitle: Text(subtitle, style: AppTheme.bodyMedium),
      trailing: trailing,
    );
  }

  Widget _buildSwitchTile({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return SwitchListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      title: Text(title, style: AppTheme.titleLarge.copyWith(fontSize: 16)),
      subtitle: Text(subtitle, style: AppTheme.bodyMedium),
      value: value,
      onChanged: onChanged,
      activeColor: AppTheme.primary,
      activeTrackColor: AppTheme.primary.withOpacity(0.3),
    );
  }

  Widget _buildPermissionTile(String title, bool granted) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      title: Text(title, style: AppTheme.bodyLarge),
      trailing: Icon(
        granted ? Icons.check_circle : Icons.error,
        color: granted ? AppTheme.success : AppTheme.error,
        size: 20,
      ),
    );
  }
}
