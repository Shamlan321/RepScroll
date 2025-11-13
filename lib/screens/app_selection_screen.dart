import 'package:flutter/material.dart';
import '../services/blocked_apps_service.dart';
import '../services/installed_apps_service.dart';
import '../services/app_usage_monitor.dart';
import '../theme/app_theme.dart';

class AppSelectionScreen extends StatefulWidget {
  const AppSelectionScreen({super.key});

  @override
  State<AppSelectionScreen> createState() => _AppSelectionScreenState();
}

class _AppSelectionScreenState extends State<AppSelectionScreen> {
  List<InstalledApp> _installedApps = [];
  Set<String> _blockedApps = {};
  bool _loading = true;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
    });

    try {
      // Load apps in background to avoid blocking UI
      final installedApps = await InstalledAppsService.getInstalledApps();
      final blockedApps = await BlockedAppsService.getBlockedApps();

      // Create a map of installed apps by package name for quick lookup
      final installedAppsMap = {
        for (var app in installedApps) app.packageName: app
      };

      // Add any blocked apps that aren't in the installed apps list
      // (for apps that were uninstalled but still in blocked list)
      final allApps = List<InstalledApp>.from(installedApps);
      for (final packageName in blockedApps) {
        if (!installedAppsMap.containsKey(packageName)) {
          // Add as uninstalled app (without icon)
          allApps.add(InstalledApp(
            packageName: packageName,
            appName: packageName,
            icon: null,
          ));
        }
      }

      if (mounted) {
        setState(() {
          _installedApps = allApps;
          _blockedApps = blockedApps.toSet();
          _loading = false;
        });
      }
    } catch (e) {
      print('[AppSelectionScreen] Error loading data: $e');
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }


  Future<void> _toggleApp(String packageName) async {
    final wasBlocked = _blockedApps.contains(packageName);
    
    setState(() {
      if (wasBlocked) {
        _blockedApps.remove(packageName);
      } else {
        _blockedApps.add(packageName);
      }
    });

    // Save to storage
    await BlockedAppsService.setBlockedApps(_blockedApps.toList());
    
    // Update native accessibility service
    await AppUsageMonitor.refreshBlockedApps();

    // Show feedback
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            !wasBlocked
                ? 'App added to blocked list'
                : 'App removed from blocked list',
            style: AppTheme.bodySmall,
          ),
          backgroundColor: AppTheme.cardBackground,
          duration: const Duration(seconds: 1),
        ),
      );
    }
  }

  List<InstalledApp> get _filteredApps {
    if (_searchQuery.isEmpty) {
      return _installedApps;
    }
    final query = _searchQuery.toLowerCase();
    return _installedApps.where((app) {
      return app.appName.toLowerCase().contains(query) ||
          app.packageName.toLowerCase().contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.primaryBackground,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.spacing6,
                vertical: AppTheme.spacing12,
              ),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back, color: AppTheme.textWhite),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Select Apps to Block',
                          style: AppTheme.heading3,
                        ),
                        if (_blockedApps.isNotEmpty)
                          Text(
                            '${_blockedApps.length} app${_blockedApps.length == 1 ? '' : 's'} selected',
                            style: AppTheme.labelSmall.copyWith(
                              color: AppTheme.primaryAccent,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            // Search bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppTheme.spacing6),
              child: TextField(
                style: AppTheme.bodySmall.copyWith(color: AppTheme.textWhite),
                decoration: InputDecoration(
                  hintText: 'Search apps...',
                  hintStyle: AppTheme.labelSmall,
                  prefixIcon: const Icon(Icons.search, color: AppTheme.textGray400),
                  filled: true,
                  fillColor: AppTheme.cardBackground,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.spacing4,
                    vertical: AppTheme.spacing3,
                  ),
                ),
                onChanged: (value) {
                  setState(() {
                    _searchQuery = value;
                  });
                },
              ),
            ),
            const SizedBox(height: AppTheme.spacing4),
            // Info banner
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppTheme.spacing6),
              child: Container(
                padding: const EdgeInsets.all(AppTheme.spacing4),
                decoration: BoxDecoration(
                  color: AppTheme.primaryAccent.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                  border: Border.all(
                    color: AppTheme.primaryAccent.withOpacity(0.3),
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: AppTheme.primaryAccent,
                      size: 20,
                    ),
                    const SizedBox(width: AppTheme.spacing3),
                    Expanded(
                      child: Text(
                        'Selected apps share the same time limit. Time used in one app reduces time available for all.',
                        style: AppTheme.labelSmall.copyWith(
                          color: AppTheme.primaryAccent,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppTheme.spacing4),
            // Apps list
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _filteredApps.isEmpty
                      ? Center(
                          child: Text(
                            _searchQuery.isEmpty
                                ? 'No apps found'
                                : 'No apps match your search',
                            style: AppTheme.bodyMedium.copyWith(
                              color: AppTheme.textGray400,
                            ),
                          ),
                        )
                      : ListView.builder(
                          itemCount: _filteredApps.length,
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppTheme.spacing6,
                          ),
                          itemBuilder: (context, index) {
                            final app = _filteredApps[index];
                            final isBlocked = _blockedApps.contains(app.packageName);

                            return Container(
                              margin: const EdgeInsets.only(bottom: AppTheme.spacing3),
                              decoration: AppTheme.cardDecoration,
                              child: ListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: AppTheme.spacing4,
                                  vertical: AppTheme.spacing2,
                                ),
                                leading: Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: AppTheme.secondaryBackground,
                                    borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                                  ),
                                  child: app.icon != null
                                      ? ClipRRect(
                                          borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                                          child: Image(
                                            image: app.icon!,
                                            width: 48,
                                            height: 48,
                                            fit: BoxFit.cover,
                                            errorBuilder: (context, error, stackTrace) {
                                              return Icon(
                                                Icons.android,
                                                color: AppTheme.textGray400,
                                                size: 24,
                                              );
                                            },
                                          ),
                                        )
                                      : Icon(
                                          Icons.android,
                                          color: AppTheme.textGray400,
                                          size: 24,
                                        ),
                                ),
                                title: Text(
                                  app.appName,
                                  style: AppTheme.bodySmall.copyWith(
                                    color: AppTheme.textWhite,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(
                                  app.packageName,
                                  style: AppTheme.labelSmall,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                trailing: Switch(
                                  value: isBlocked,
                                  onChanged: (_) => _toggleApp(app.packageName),
                                  activeColor: AppTheme.primaryAccent,
                                ),
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

