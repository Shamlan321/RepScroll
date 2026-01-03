import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../services/stats_service.dart';
import 'design_system/glass_container.dart';

class ExpandableStatsCard extends StatefulWidget {
  final int totalReps;
  final double todayTimeSavedHours;
  
  const ExpandableStatsCard({
    super.key,
    required this.totalReps,
    required this.todayTimeSavedHours,
  });

  @override
  State<ExpandableStatsCard> createState() => _ExpandableStatsCardState();
}

class _ExpandableStatsCardState extends State<ExpandableStatsCard> {
  bool _expanded = false;
  
  // Future stats
  Future<int>? _weeklyTimeSaved;
  Future<int>? _monthlyTimeSaved;

  @override
  void initState() {
    super.initState();
    _loadExtendedStats();
  }

  void _loadExtendedStats() {
    // For now, we'll calculate these from weekly stats if available, or estimate
    _weeklyTimeSaved = _calculateWeeklySaved();
    _monthlyTimeSaved = _calculateMonthlySaved();
  }

  Future<int> _calculateWeeklySaved() async {
    final stats = await StatsService.getDailyStats(days: 7);
    final baseline = await StatsService.getBaselineUsage();
    final installDate = await StatsService.getInstallationDate();
    // Normalize install date to midnight for comparison
    final installDateMidnight = DateTime(installDate.year, installDate.month, installDate.day);

    int totalSavedMin = 0;
    
    for (var s in stats) {
      // Normalize stats date
      final statsDateMidnight = DateTime(s.date.year, s.date.month, s.date.day);
      
      // If stat date is BEFORE install date, skip (count as 0 saved)
      if (statsDateMidnight.isBefore(installDateMidnight)) {
        continue;
      }

      final baselineMin = baseline * 60;
      final saved = baselineMin - s.timeUsedMinutes;
      totalSavedMin += saved; 
    }
    return totalSavedMin;
  }
  
  Future<int> _calculateMonthlySaved() async {
    // Approximation for now based on weekly
    final weekly = await _calculateWeeklySaved();
    return weekly * 4; 
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Main Row (Always Visible)
        Row(
          children: [
            Expanded(
              child: _buildSummaryCard(
                icon: Icons.emoji_events_outlined,
                iconColor: AppTheme.secondary,
                label: 'TOTAL REPS',
                value: '${widget.totalReps}',
                subLabel: 'All time pushups',
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildSummaryCard(
                icon: Icons.access_time,
                iconColor: AppTheme.success,
                label: 'SAVED TODAY',
                value: '${widget.todayTimeSavedHours.toStringAsFixed(1)}h',
                subLabel: 'Time reclaimed',
              ),
            ),
          ],
        ),
        
        // Expansion Button
        GestureDetector(
          onTap: () => setState(() => _expanded = !_expanded),
          child: Container(
            margin: const EdgeInsets.only(top: 12),
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.surface.withOpacity(0.3),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withOpacity(0.05)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  _expanded ? 'Show Less' : 'View More Statistics',
                  style: AppTheme.labelSmall.copyWith(color: AppTheme.textDim),
                ),
                const SizedBox(width: 4),
                Icon(
                  _expanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                  size: 16,
                  color: AppTheme.textDim,
                ),
              ],
            ),
          ),
        ),

        // Expanded Content
        AnimatedCrossFade(
          firstChild: const SizedBox(width: double.infinity),
          secondChild: Padding(
            padding: const EdgeInsets.only(top: 16),
            child: GlassContainer(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Text('ESTIMATED TIME SAVED', style: AppTheme.labelLarge.copyWith(color: AppTheme.textSecondary)),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildExtendedStat('This Week', _weeklyTimeSaved),
                      Container(width: 1, height: 40, color: Colors.white10),
                      _buildExtendedStat('This Month', _monthlyTimeSaved),
                    ],
                  ),
                ],
              ),
            ),
          ),
          crossFadeState: _expanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
          duration: const Duration(milliseconds: 300),
        ),
      ],
    );
  }

  Widget _buildSummaryCard({
    required IconData icon,
    required Color iconColor,
    required String label,
    required String value,
    required String subLabel,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface.withOpacity(0.5),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.surfaceHighlight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: iconColor, size: 18),
              const SizedBox(width: 8),
              Text(label, style: AppTheme.labelLarge.copyWith(fontSize: 10)),
            ],
          ),
          const SizedBox(height: 8),
          Text(value, style: AppTheme.headlineMedium),
          Text(subLabel, style: AppTheme.bodyMedium.copyWith(fontSize: 10, color: AppTheme.textDim)),
        ],
      ),
    );
  }

  Widget _buildExtendedStat(String label, Future<int>? future) {
    return FutureBuilder<int>(
      future: future,
      builder: (context, snapshot) {
        final minutes = snapshot.data ?? 0;
        final hours = (minutes / 60).toStringAsFixed(1);
        final isLoading = snapshot.connectionState == ConnectionState.waiting;
        
        return Column(
          children: [
            isLoading 
                ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : Text('${hours}h', style: AppTheme.headlineMedium.copyWith(fontSize: 20)),
            const SizedBox(height: 4),
            Text(label, style: AppTheme.bodySmall.copyWith(color: AppTheme.textDim)),
          ],
        );
      },
    );
  }
}
