import 'dart:async';
import 'dart:typed_data'; // Required for Uint8List
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../services/installed_apps_service.dart';
import '../services/blocked_apps_service.dart';
import '../services/app_usage_monitor.dart';
import 'design_system/glass_container.dart';
import 'app_icon.dart';

class AppSelectionList extends StatefulWidget {
  final Function(int)? onSelectionChanged;
  final Function(List<String>)? onAppsSelected;

  const AppSelectionList({
    super.key,
    this.onSelectionChanged,
    this.onAppsSelected,
  });

  @override
  State<AppSelectionList> createState() => _AppSelectionListState();
}

class _AppSelectionListState extends State<AppSelectionList> with SingleTickerProviderStateMixin {
  List<InstalledApp> _allApps = [];
  List<InstalledApp> _filteredApps = [];
  Set<String> _blockedPackages = {};
  bool _isLoading = true;
  String _searchQuery = '';
  Timer? _debounce;
  
  // Shimmer animation
  late AnimationController _shimmerController;

  @override
  void initState() {
    super.initState();
    _shimmerController = AnimationController(
       vsync: this,
       duration: const Duration(milliseconds: 1500), // Faster shimmer
    )..repeat();

    // Defer loading to allow UI to render first (Fixes navigation lag)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadApps();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _shimmerController.dispose();
    super.dispose();
  }

  Future<void> _loadApps() async {
    try {
      final futures = await Future.wait([
        InstalledAppsService.getInstalledApps(),
        BlockedAppsService.getBlockedApps(),
      ]);

      final apps = futures[0] as List<InstalledApp>;
      final blocked = futures[1] as List<String>;

      // Sort alphabetically
      apps.sort((a, b) => a.appName.toLowerCase().compareTo(b.appName.toLowerCase()));

      if (mounted) {
        setState(() {
          _allApps = apps;
          _filteredApps = apps;
          _blockedPackages = blocked.toSet();
          _isLoading = false;
        });
        widget.onSelectionChanged?.call(_blockedPackages.length);
        widget.onAppsSelected?.call(_blockedPackages.toList());
      }
    } catch (e) {
      debugPrint('[AppSelectionList] Error loading apps: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _onSearchChanged(String query) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      setState(() {
        _searchQuery = query;
        if (query.isEmpty) {
          _filteredApps = _allApps;
        } else {
          final lower = query.toLowerCase();
          _filteredApps = _allApps.where((app) {
            return app.appName.toLowerCase().contains(lower) ||
                app.packageName.toLowerCase().contains(lower);
          }).toList();
        }
      });
    });
  }

  Future<void> _toggleApp(String packageName) async {
    setState(() {
      if (_blockedPackages.contains(packageName)) {
        _blockedPackages.remove(packageName);
      } else {
        _blockedPackages.add(packageName);
      }
    });
    
    widget.onSelectionChanged?.call(_blockedPackages.length);
    widget.onAppsSelected?.call(_blockedPackages.toList());

    // Persist changes
    await BlockedAppsService.setBlockedApps(_blockedPackages.toList());
    await AppUsageMonitor.refreshBlockedApps();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Search Bar
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: GlassContainer(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            borderRadius: BorderRadius.circular(16),
            child: TextField(
              style: AppTheme.bodyMedium.copyWith(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Search installed apps...',
                hintStyle: AppTheme.bodyMedium.copyWith(color: AppTheme.textSecondary),
                border: InputBorder.none,
                icon: const Icon(Icons.search, color: AppTheme.primary),
              ),
              onChanged: _onSearchChanged,
            ),
          ),
        ),

        // List
        Expanded(
          child: _isLoading 
            ? _buildShimmerList()
            : _filteredApps.isEmpty
                ? Center(
                    child: Text(
                      'No apps found',
                      style: AppTheme.bodyLarge.copyWith(color: AppTheme.textSecondary),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.only(bottom: 100),
                    itemCount: _filteredApps.length,
                    itemBuilder: (context, index) {
                      final app = _filteredApps[index];
                      final isSelected = _blockedPackages.contains(app.packageName);
                      return _AppListItem(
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

  Widget _buildShimmerList() {
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 100),
      itemCount: 15, // Approximate number of items on screen
      physics: const NeverScrollableScrollPhysics(),
      itemBuilder: (context, index) {
        return AnimatedBuilder(
          animation: _shimmerController,
          builder: (context, child) {
             final gradient = LinearGradient(
              colors: [
                Colors.white.withOpacity(0.05),
                Colors.white.withOpacity(0.1),
                Colors.white.withOpacity(0.05),
              ],
              stops: const [0.1, 0.5, 0.9],
              begin: Alignment(-1.0 + (_shimmerController.value * 3), 0),
              end: Alignment(1.0 + (_shimmerController.value * 3), 0),
            );
            
            return ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              leading: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  gradient: gradient,
                ),
              ),
              title: Container(
                width: 80,
                height: 16,
                 margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  gradient: gradient,
                ),
              ),
              subtitle: Container(
                width: 140,
                height: 12,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  gradient: gradient,
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _AppListItem extends StatelessWidget {
  final InstalledApp app;
  final bool isSelected;
  final VoidCallback onTap;

  const _AppListItem({
    required this.app,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      leading: SizedBox(
        width: 48,
        height: 48,
        child: AppIcon(
          packageName: app.packageName,
          initialIconBytes: app.iconBytes,
        ),
      ),
      title: Text(
        app.appName,
        style: AppTheme.bodyLarge.copyWith(
          color: isSelected ? AppTheme.primary : Colors.white,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      subtitle: Text(
        app.packageName,
        style: AppTheme.labelSmall.copyWith(color: AppTheme.textSecondary),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primary : Colors.white.withOpacity(0.05),
          shape: BoxShape.circle,
        ),
        child: Icon(
          isSelected ? Icons.lock : Icons.lock_open,
          color: isSelected ? Colors.white : AppTheme.textSecondary,
          size: 20,
        ),
      ),
    );
  }
}
