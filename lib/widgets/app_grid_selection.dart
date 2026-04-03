import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../services/installed_apps_service.dart';
import '../services/blocked_apps_service.dart';
import '../services/app_usage_monitor.dart';

class AppGridSelection extends StatefulWidget {
  final VoidCallback? onComplete;
  final bool isOnboarding;
  final Function(int)? onSelectionChanged; // Add this

  const AppGridSelection({
    super.key,
    this.onComplete,
    this.isOnboarding = false,
    this.onSelectionChanged,
  });

  @override
  State<AppGridSelection> createState() => _AppGridSelectionState();
}

class _AppGridSelectionState extends State<AppGridSelection> {
  List<InstalledApp> _installedApps = [];
  Set<String> _blockedApps = {};
  bool _isLoading = true;
  String _searchQuery = '';
  List<InstalledApp> _filteredApps = [];
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    super.dispose();
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    try {
      final results = await Future.wait([
        InstalledAppsService.getInstalledApps(),
        BlockedAppsService.getBlockedApps(),
      ]);

      if (!mounted) return;

      final apps = results[0] as List<InstalledApp>;
      final blocked = results[1] as List<String>;

      // Ensure blocked apps are in the list even if not found in installed (edge case)
      for (final pkg in blocked) {
        if (!apps.any((a) => a.packageName == pkg)) {
          apps.add(InstalledApp(
            packageName: pkg,
            appName: pkg.split('.').last,
            iconBytes: null,
          ));
        }
      }
      
      apps.sort((a, b) => a.appName.toLowerCase().compareTo(b.appName.toLowerCase()));

      setState(() {
        _installedApps = apps;
        _blockedApps = blocked.toSet();
        _isLoading = false;
        _filteredApps = apps;
      });
      
      widget.onSelectionChanged?.call(_blockedApps.length);
    } catch (e) {
      debugPrint('[AppGrid] Error loading: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _updateFilteredApps() {
    if (_searchQuery.isEmpty) {
      setState(() => _filteredApps = _installedApps);
    } else {
      final query = _searchQuery.toLowerCase();
      setState(() {
        _filteredApps = _installedApps.where((app) {
          return app.appName.toLowerCase().contains(query) ||
              app.packageName.toLowerCase().contains(query);
        }).toList();
      });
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

    // Save
    await BlockedAppsService.setBlockedApps(_blockedApps.toList());
    await AppUsageMonitor.refreshBlockedApps();
    
    widget.onSelectionChanged?.call(_blockedApps.length);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Search Bar
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.08),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white.withOpacity(0.1)),
            ),
            child: TextField(
              onChanged: (value) {
                setState(() => _searchQuery = value);
                _searchDebounce?.cancel();
                _searchDebounce = Timer(const Duration(milliseconds: 300), _updateFilteredApps);
              },
              style: AppTheme.bodySmall.copyWith(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Search apps...',
                hintStyle: AppTheme.bodySmall.copyWith(color: AppTheme.textGray500),
                prefixIcon: const Icon(Icons.search, color: Colors.white70),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              ),
            ),
          ),
        ),

        // Grid
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _filteredApps.isEmpty
                  ? Center(
                      child: Text(
                        'No apps found',
                        style: AppTheme.bodyMedium.copyWith(color: AppTheme.textGray500),
                      ),
                    )
                  : GridView.builder(
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 100), // Bottom padding for FAB/Buttons
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                        childAspectRatio: 0.85,
                      ),
                      itemCount: _filteredApps.length,
                      itemBuilder: (context, index) {
                        final app = _filteredApps[index];
                        final isSelected = _blockedApps.contains(app.packageName);
                        return _AppGridItem(
                          app: app,
                          isSelected: isSelected,
                          onTap: () => _toggleApp(app.packageName),
                        );
                      },
                    ),
        ),
      ],
    );
  }
}

class _AppGridItem extends StatelessWidget {
  final InstalledApp app;
  final bool isSelected;
  final VoidCallback onTap;

  const _AppGridItem({
    required this.app,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.surfaceHighlight : AppTheme.surface.withOpacity(0.3),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppTheme.primary : Colors.transparent,
            width: 2,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: app.icon != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image(
                            image: app.icon!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const Icon(Icons.android, color: Colors.white),
                          ),
                        )
                      : const Icon(Icons.android, color: Colors.white),
                ),
                if (isSelected)
                  Positioned(
                    right: -4,
                    top: -4,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: const BoxDecoration(
                        color: AppTheme.primary,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.lock,
                        size: 12,
                        color: Colors.white,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                app.appName,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.labelLarge.copyWith(
                  fontSize: 12,
                  color: isSelected ? Colors.white : AppTheme.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
