import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';

import '../services/app_usage_monitor.dart';
import '../services/blocked_apps_service.dart';
import '../services/installed_apps_service.dart';
import '../services/time_bank_manager.dart';
import '../theme/app_theme.dart';
import '../widgets/gradient_background.dart';

class AppSelectionScreen extends StatefulWidget {
  final VoidCallback? onComplete;

  const AppSelectionScreen({super.key, this.onComplete});

  @override
  State<AppSelectionScreen> createState() => _AppSelectionScreenState();
}

class _AppSelectionScreenState extends State<AppSelectionScreen> {
  List<InstalledApp> _installedApps = [];
  Set<String> _blockedApps = {};
  bool _loading = true;
  String _searchQuery = '';
  List<InstalledApp> _filteredApps = [];
  final Map<String, InstalledApp> _appCache = {};
  final ScrollController _scrollController = ScrollController();
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchDebounce?.cancel();
    super.dispose();
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    setState(() => _loading = true);
    
    try {
      // Load data in parallel and cache results
      final results = await Future.wait([
        InstalledAppsService.getInstalledApps(),
        BlockedAppsService.getBlockedApps(),
      ]);
      
      if (!mounted) return;
      
      final installedApps = results[0] as List<InstalledApp>;
      final blockedApps = results[1] as List<String>;
      
      // Build app cache for faster lookups
      _appCache.clear();
      for (final app in installedApps) {
        _appCache[app.packageName] = app;
      }
      
      // Add missing blocked apps that aren't installed
      final allApps = List<InstalledApp>.from(installedApps);
      for (final packageName in blockedApps) {
        if (!_appCache.containsKey(packageName)) {
          final app = InstalledApp(
            packageName: packageName,
            appName: packageName.split('.').last,
            icon: null,
          );
          allApps.add(app);
          _appCache[packageName] = app;
        }
      }
      
      // Sort apps alphabetically for consistent display
      allApps.sort((a, b) => a.appName.toLowerCase().compareTo(b.appName.toLowerCase()));

      if (!mounted) return;
      setState(() {
        _installedApps = allApps;
        _blockedApps = blockedApps.toSet();
        _loading = false;
      });
      
      // Update filtered apps after state is set
      _updateFilteredApps();
    } catch (e) {
      debugPrint('[AppSelectionScreen] Error loading data: $e');
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  void _updateFilteredApps() {
    if (!mounted) return;
    
    List<InstalledApp> filtered;
    if (_searchQuery.isEmpty) {
      filtered = _installedApps;
    } else {
      final query = _searchQuery.toLowerCase();
      filtered = _installedApps.where((app) {
        return app.appName.toLowerCase().contains(query) ||
            app.packageName.toLowerCase().contains(query);
      }).toList();
    }
    
    setState(() {
      _filteredApps = filtered;
    });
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

    await BlockedAppsService.setBlockedApps(_blockedApps.toList());
    await AppUsageMonitor.refreshBlockedApps();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.black.withOpacity(0.7),
          content: Text(
            wasBlocked
                ? 'App removed from restricted list'
                : 'App added to restricted list',
            style: AppTheme.bodySmall,
          ),
          duration: const Duration(milliseconds: 900),
        ),
      );
    }
  }



  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: GradientBackground(
        overlay: _AnimatedAppsBackdrop(),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
                child: Row(
                  children: [
                    if (widget.onComplete == null)
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
                      ),
                    if (widget.onComplete == null) const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (widget.onComplete != null)
                            _ProgressDots(currentStep: 5, totalSteps: 5)
                          else
                            _ProgressDots(currentStep: 4, totalSteps: 4),
                          const SizedBox(height: 12),
                          Text(
                            'Select apps to block',
                            style: AppTheme.heading3.copyWith(fontWeight: FontWeight.w900),
                          ),
                          if (_blockedApps.isNotEmpty)
                            Text(
                              '${_blockedApps.length} selected',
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
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: Colors.white.withOpacity(0.1)),
                  ),
                  child: TextField(
                    onChanged: (value) {
                      setState(() {
                        _searchQuery = value;
                      });
                      
                      // Debounce search to avoid excessive filtering
                      _searchDebounce?.cancel();
                      _searchDebounce = Timer(const Duration(milliseconds: 300), () {
                        _updateFilteredApps();
                      });
                    },
                    style: AppTheme.bodySmall.copyWith(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Search apps...',
                      hintStyle: AppTheme.bodySmall.copyWith(
                        color: AppTheme.textGray500,
                      ),
                      prefixIcon: const Icon(Icons.search, color: Colors.white70),
                      border: InputBorder.none,
                      contentPadding:
                          const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: Colors.white.withOpacity(0.1)),
                  ),
                  child: Text(
                    'Selected apps share the same time bank. Time used in one reduces time available for all.',
                    style: AppTheme.labelSmall.copyWith(
                      color: AppTheme.textGray500,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: _loading
                    ? const Center(
                        child: CircularProgressIndicator(
                          valueColor: AlwaysStoppedAnimation(AppTheme.primaryAccent),
                        ),
                      )
                    : _buildAppList(),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                  child: ElevatedButton(
                    onPressed: () async {
                      if (widget.onComplete != null) {
                        // Only reset time bank during initial onboarding setup
                        await TimeBankManager.resetToDailyLimit();
                        widget.onComplete!();
                      } else {
                        // For post-onboarding app selection changes, just navigate back
                        Navigator.of(context).pushNamed('/dashboard');
                      }
                    },
                    style: AppTheme.primaryButtonStyleLarge.copyWith(
                      backgroundColor: const MaterialStatePropertyAll(AppTheme.primaryAccent),
                      foregroundColor: const MaterialStatePropertyAll(AppTheme.textBlack),
                    ),
                    child: const Text('Finish Setup'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAppList() {
    final apps = _filteredApps;
    if (apps.isEmpty) {
      return Center(
        child: Text(
          _searchQuery.isEmpty ? 'No apps found on this device' : 'No apps match your search',
          style: AppTheme.bodyMedium.copyWith(color: AppTheme.textGray500),
        ),
      );
    }

    return RepaintBoundary(
      child: Scrollbar(
        thickness: 4,
        radius: const Radius.circular(2),
        thumbVisibility: true,
        controller: _scrollController,
        child: ListView.builder(
          controller: _scrollController,
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          itemCount: apps.length,
          // Use itemExtent for better performance - ensures consistent sizing
          itemExtent: 88, // Height of each item including padding
          addAutomaticKeepAlives: false,
          addRepaintBoundaries: false,
          itemBuilder: (context, index) {
            final app = apps[index];
            final isBlocked = _blockedApps.contains(app.packageName);

            return RepaintBoundary(
              key: ValueKey(app.packageName), // Prevent unnecessary rebuilds
              child: Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _AppListItemOptimized(
                  key: ValueKey('${app.packageName}_${isBlocked}'),
                  app: app,
                  isBlocked: isBlocked,
                  onToggle: () => _toggleApp(app.packageName),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

// Optimized list item widget for better performance
class _AppListItemOptimized extends StatelessWidget {
  final InstalledApp app;
  final bool isBlocked;
  final VoidCallback onToggle;

  const _AppListItemOptimized({
    super.key,
    required this.app,
    required this.isBlocked,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onToggle,
      borderRadius: BorderRadius.circular(24),
      child: Ink(
        height: 76, // Fixed height for consistent list performance
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: LinearGradient(
            colors: isBlocked
                ? [
                    const Color(0xFF6A4CFF).withOpacity(0.65),
                    const Color(0xFF7C3AED).withOpacity(0.45),
                  ]
                : [
                    Colors.white.withOpacity(0.04),
                    Colors.white.withOpacity(0.02),
                  ],
          ),
          border: Border.all(
            color: isBlocked
                ? Colors.transparent
                : Colors.white.withOpacity(0.08),
          ),
        ),
        child: Row(
          children: [
            _AppIcon(app: app),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    app.appName,
                    style: AppTheme.bodySmall.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    app.packageName,
                    style: AppTheme.labelSmall.copyWith(
                      color: AppTheme.textGray500,
                      fontSize: 11,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Switch.adaptive(
              value: isBlocked,
              onChanged: (_) => onToggle(),
              activeColor: AppTheme.primaryAccent,
            ),
          ],
        ),
      ),
    );
  }
}

class _AppIcon extends StatelessWidget {
  final InstalledApp app;

  const _AppIcon({required this.app});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: Colors.white.withOpacity(0.1),
      ),
      child: app.icon != null
          ? ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image(
                image: app.icon!,
                width: 44,
                height: 44,
                fit: BoxFit.cover,
                filterQuality: FilterQuality.low, // Improve performance
                errorBuilder: (_, __, ___) =>
                    const Icon(Icons.apps, color: Colors.white, size: 24),
              ),
            )
          : const Icon(Icons.apps, color: Colors.white, size: 24),
    );
  }
}

class _AnimatedAppsBackdrop extends StatefulWidget {
  @override
  State<_AnimatedAppsBackdrop> createState() => _AnimatedAppsBackdropState();
}

class _AnimatedAppsBackdropState extends State<_AnimatedAppsBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Stack(
          children: [
            Positioned(
              top: -140 + 70 * _controller.value,
              left: -110,
              child: _blurBlob(const Color(0xFF7C3AED), 300),
            ),
            Positioned(
              bottom: -160 + 70 * (1 - _controller.value),
              right: -130,
              child: _blurBlob(const Color(0xFF00B4D8), 280),
            ),
          ],
        );
      },
    );
  }

  Widget _blurBlob(Color color, double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withOpacity(0.22),
        shape: BoxShape.circle,
      ),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 120, sigmaY: 120),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _ProgressDots extends StatelessWidget {
  final int currentStep;
  final int totalSteps;

  const _ProgressDots({required this.currentStep, required this.totalSteps});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(totalSteps, (index) {
        final active = index + 1 == currentStep;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          margin: const EdgeInsets.symmetric(horizontal: 6),
          width: active ? 24 : 8,
          height: 8,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: active ? AppTheme.primaryAccent : Colors.white.withOpacity(0.2),
          ),
        );
      }),
    );
  }
}
