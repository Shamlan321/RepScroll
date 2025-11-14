// StatsService - centralised statistics, streak and achievement tracking.

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/stats_models.dart';
import '../utils/date_helpers.dart';

class StatsService {
  static const String _keyDailyPushups = 'daily_pushups';
  static const String _keyDailyTimeEarned = 'daily_time_earned_minutes';
  static const String _keyDailyTimeUsed = 'daily_time_used_minutes';
  static const String _keyLastStatsDate = 'last_stats_date';

  // History & lifetime
  static const String _keyStatsHistory = 'stats_history_v1';
  static const String _keyLifetimePushups = 'lifetime_pushups';
  static const String _keyLifetimeTimeEarned = 'lifetime_time_earned_minutes';
  static const String _keyMaxSessionPushups = 'max_session_pushups';

  // Streak tracking
  static const String _keyCurrentStreak = 'current_streak';
  static const String _keyBestStreak = 'best_streak';
  static const String _keyLastPushupDate = 'last_pushup_date';

  // Achievements
  static const String _keyAchievements = 'achievements_v1';

  // Shared with TimeBankManager
  static const String _keyDailyResetTime = 'daily_reset_time';

  static const int _historyMaxDays = 60;

  static final List<_AchievementDefinition> _achievementDefinitions = [
    _AchievementDefinition(
      id: 'streak_7',
      title: '7 Day',
      description: 'Maintain a 7-day streak.',
      emoji: '🔥',
      unlockCondition: (ctx) => ctx.bestStreak >= 7,
    ),
    _AchievementDefinition(
      id: 'pushups_100',
      title: '100',
      description: 'Complete 100 pushups total.',
      emoji: '💪',
      unlockCondition: (ctx) => ctx.lifetimePushups >= 100,
    ),
    _AchievementDefinition(
      id: 'speed_50',
      title: 'Speed',
      description: 'Finish 50 pushups in a single session.',
      emoji: '⚡',
      unlockCondition: (ctx) => ctx.bestSessionPushups >= 50,
    ),
    _AchievementDefinition(
      id: 'pushups_1000',
      title: '1000',
      description: 'Reach 1,000 lifetime pushups.',
      emoji: '🏆',
      unlockCondition: (ctx) => ctx.lifetimePushups >= 1000,
    ),
    _AchievementDefinition(
      id: 'streak_30',
      title: '30 Day',
      description: 'Maintain a 30-day streak.',
      emoji: '🌟',
      unlockCondition: (ctx) => ctx.bestStreak >= 30,
    ),
    _AchievementDefinition(
      id: 'legend_2000',
      title: 'Legend',
      description: 'Reach 2,000 lifetime pushups.',
      emoji: '👑',
      unlockCondition: (ctx) => ctx.lifetimePushups >= 2000,
    ),
    _AchievementDefinition(
      id: 'elite_time',
      title: 'Elite',
      description: 'Earn 3,000 minutes (50 hours) of screen time.',
      emoji: '💎',
      unlockCondition: (ctx) => ctx.lifetimeTimeEarnedMinutes >= 3000,
    ),
    _AchievementDefinition(
      id: 'focus_week',
      title: 'Focus',
      description: 'Complete pushups on 5 of the last 7 days.',
      emoji: '🎯',
      unlockCondition: (ctx) => ctx.daysWithPushupsLast7 >= 5,
    ),
  ];

  /// Ensures that daily counters align with the current reset window.
  static Future<void> ensureDailyStatsUpToDate() async {
    await _checkDailyReset();
  }

  // --- Daily counters -------------------------------------------------------

  static Future<int> getTodayPushups() async {
    await _checkDailyReset();
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyDailyPushups) ?? 0;
  }

  static Future<int> getTodayTimeEarned() async {
    await _checkDailyReset();
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyDailyTimeEarned) ?? 0;
  }

  static Future<int> getTodayTimeUsed() async {
    await _checkDailyReset();
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyDailyTimeUsed) ?? 0;
  }

  static Future<void> addPushups(int count) async {
    if (count <= 0) return;
    final prefs = await SharedPreferences.getInstance();
    await _ensureDailyCounters(prefs);

    final current = prefs.getInt(_keyDailyPushups) ?? 0;
    final updated = current + count;
    await prefs.setInt(_keyDailyPushups, updated);

    final dayKey = prefs.getString(_keyLastStatsDate)!;
    await _updateHistoryForDate(
      prefs,
      dayKey,
      pushupsDelta: count,
    );

    final lifetime = prefs.getInt(_keyLifetimePushups) ?? 0;
    await prefs.setInt(_keyLifetimePushups, lifetime + count);

    await _updateStreak(prefs, dayKey);
  }

  static Future<void> addTimeEarned(int minutes) async {
    if (minutes == 0) return;
    final prefs = await SharedPreferences.getInstance();
    await _ensureDailyCounters(prefs);

    final current = prefs.getInt(_keyDailyTimeEarned) ?? 0;
    await prefs.setInt(_keyDailyTimeEarned, current + minutes);

    final dayKey = prefs.getString(_keyLastStatsDate)!;
    await _updateHistoryForDate(
      prefs,
      dayKey,
      timeEarnedDelta: minutes,
    );

    final lifetime = prefs.getInt(_keyLifetimeTimeEarned) ?? 0;
    await prefs.setInt(_keyLifetimeTimeEarned, lifetime + minutes);
  }

  /// Adds used time in seconds (converted to minutes).
  static Future<void> addTimeUsed(int seconds) async {
    if (seconds <= 0) return;
    final prefs = await SharedPreferences.getInstance();
    await _ensureDailyCounters(prefs);

    final minutesUsed = (seconds / 60).floor();
    if (minutesUsed <= 0) return;

    final current = prefs.getInt(_keyDailyTimeUsed) ?? 0;
    await prefs.setInt(_keyDailyTimeUsed, current + minutesUsed);

    final dayKey = prefs.getString(_keyLastStatsDate)!;
    await _updateHistoryForDate(
      prefs,
      dayKey,
      timeUsedDelta: minutesUsed,
    );
  }

  static Future<void> resetTodayStats() async {
    final prefs = await SharedPreferences.getInstance();
    await _ensureDailyCounters(prefs);

    await prefs.setInt(_keyDailyPushups, 0);
    await prefs.setInt(_keyDailyTimeEarned, 0);
    await prefs.setInt(_keyDailyTimeUsed, 0);

    final dayKey = prefs.getString(_keyLastStatsDate);
    if (dayKey != null) {
      final history = await _loadHistory(prefs);
      history[dayKey] = {
        'pushups': 0,
        'timeEarned': 0,
        'timeUsed': 0,
      };
      _pruneHistory(history);
      await _saveHistory(prefs, history);
    }
  }

  // --- Aggregated stats -----------------------------------------------------

  static Future<List<int>> getWeeklyPushups() async {
    final stats = await getDailyStats(days: 7);
    return stats.map((s) => s.pushups).toList();
  }

  static Future<int> getWeeklyTotalPushups() async {
    final stats = await getDailyStats(days: 7);
    return stats.fold<int>(0, (sum, item) => sum + item.pushups);
  }

  static Future<int> getActiveDays() async {
    final stats = await getDailyStats(days: 7);
    return stats.where((s) => s.pushups > 0).length;
  }

  static Future<int> getDailyAverage() async {
    final stats = await getDailyStats(days: 7);
    final total = stats.fold<int>(0, (sum, item) => sum + item.pushups);
    return stats.isEmpty ? 0 : (total / stats.length).round();
  }

  static Future<int> getStreak() async {
    return getCurrentStreak();
  }

  static Future<int> getCurrentStreak() async {
    await _checkDailyReset();
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyCurrentStreak) ?? 0;
  }

  static Future<int> getBestStreak() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyBestStreak) ?? 0;
  }

  static Future<int> getLifetimePushups() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyLifetimePushups) ?? 0;
  }

  static Future<int> getLifetimeTimeEarnedMinutes() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyLifetimeTimeEarned) ?? 0;
  }

  static Future<int> getMaxSessionPushups() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyMaxSessionPushups) ?? 0;
  }

  static Future<LifetimeStats> getLifetimeStats() async {
    final prefs = await SharedPreferences.getInstance();
    return LifetimeStats(
      totalPushups: prefs.getInt(_keyLifetimePushups) ?? 0,
      totalTimeEarnedMinutes: prefs.getInt(_keyLifetimeTimeEarned) ?? 0,
      bestStreak: prefs.getInt(_keyBestStreak) ?? 0,
      bestSessionPushups: prefs.getInt(_keyMaxSessionPushups) ?? 0,
    );
  }

  static Future<List<DailyStats>> getDailyStats({int days = 7}) async {
    final prefs = await SharedPreferences.getInstance();
    await _ensureDailyCounters(prefs);
    return _getDailyStatsInternal(prefs, days: days);
  }

  static Future<List<bool>> getRecentActivity({int days = 14}) async {
    final stats = await getDailyStats(days: days);
    return stats.map((s) => s.pushups > 0).toList();
  }

  static Future<void> recordPushupSession(int pushups, int minutesEarned) async {
    final prefs = await SharedPreferences.getInstance();
    final bestSession = prefs.getInt(_keyMaxSessionPushups) ?? 0;
    if (pushups > bestSession) {
      await prefs.setInt(_keyMaxSessionPushups, pushups);
    }
    await _evaluateAchievements(prefs: prefs);
  }

  static Future<List<AchievementStatus>> getAchievementStatuses() async {
    final prefs = await SharedPreferences.getInstance();
    await _ensureDailyCounters(prefs);
    await _evaluateAchievements(prefs: prefs);

    final state = await _loadAchievementState(prefs);
    return _achievementDefinitions.map((def) {
      final unlockedAtIso = state[def.id] as String?;
      final unlockedAt =
          unlockedAtIso != null ? DateTime.tryParse(unlockedAtIso) : null;
      return AchievementStatus(
        id: def.id,
        title: def.title,
        description: def.description,
        emoji: def.emoji,
        unlocked: unlockedAt != null,
        unlockedAt: unlockedAt,
      );
    }).toList();
  }

  // --- Private helpers ------------------------------------------------------

  static Future<void> _checkDailyReset() async {
    final prefs = await SharedPreferences.getInstance();
    await _ensureDailyCounters(prefs);
  }

  static Future<void> _ensureDailyCounters(SharedPreferences prefs) async {
    final currentDayKey = _currentStatsDayKey(prefs);
    final lastDayKey = prefs.getString(_keyLastStatsDate);
    if (lastDayKey == currentDayKey) {
      return;
    }

    await _handleStreakResetIfMissedDay(prefs, currentDayKey);
    await prefs.setInt(_keyDailyPushups, 0);
    await prefs.setInt(_keyDailyTimeEarned, 0);
    await prefs.setInt(_keyDailyTimeUsed, 0);
    await prefs.setString(_keyLastStatsDate, currentDayKey);

    await _ensureHistoryEntryExists(prefs, currentDayKey);
  }

  static String _currentStatsDayKey(
    SharedPreferences prefs, {
    DateTime? reference,
  }) {
    final resetTimeString = prefs.getString(_keyDailyResetTime) ?? '00:00';
    final hm = DateHelpers.parseHourMinute(resetTimeString);
    final now = reference ?? DateHelpers.nowLocal();
    final resetMoment = DateHelpers.effectiveResetDateTime(
      now: now,
      resetHour: hm[0],
      resetMinute: hm[1],
    );
    return DateHelpers.yyyymmdd(resetMoment);
  }

  static Future<void> _ensureHistoryEntryExists(
    SharedPreferences prefs,
    String dayKey,
  ) async {
    final history = await _loadHistory(prefs);
    if (!history.containsKey(dayKey)) {
      history[dayKey] = {'pushups': 0, 'timeEarned': 0, 'timeUsed': 0};
      _pruneHistory(history);
      await _saveHistory(prefs, history);
    }
  }

  static Future<Map<String, Map<String, dynamic>>> _loadHistory(
      SharedPreferences prefs) async {
    final raw = prefs.getString(_keyStatsHistory);
    if (raw == null || raw.isEmpty) return {};
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return decoded.map((key, value) =>
        MapEntry(key, Map<String, dynamic>.from(value as Map)));
  }

  static Future<void> _saveHistory(
    SharedPreferences prefs,
    Map<String, Map<String, dynamic>> history,
  ) async {
    await prefs.setString(_keyStatsHistory, jsonEncode(history));
  }

  static Future<void> _updateHistoryForDate(
    SharedPreferences prefs,
    String dayKey, {
    int pushupsDelta = 0,
    int timeEarnedDelta = 0,
    int timeUsedDelta = 0,
  }) async {
    final history = await _loadHistory(prefs);
    final entry = history[dayKey] ??
        <String, int>{'pushups': 0, 'timeEarned': 0, 'timeUsed': 0};

    final updatedPushups =
        (entry['pushups'] as int? ?? 0) + pushupsDelta;
    final updatedTimeEarned =
        (entry['timeEarned'] as int? ?? 0) + timeEarnedDelta;
    final updatedTimeUsed =
        (entry['timeUsed'] as int? ?? 0) + timeUsedDelta;

    history[dayKey] = {
      'pushups': updatedPushups < 0 ? 0 : updatedPushups,
      'timeEarned': updatedTimeEarned < 0 ? 0 : updatedTimeEarned,
      'timeUsed': updatedTimeUsed < 0 ? 0 : updatedTimeUsed,
    };

    _pruneHistory(history);
    await _saveHistory(prefs, history);
  }

  static void _pruneHistory(Map<String, Map<String, dynamic>> history,
      {int maxDays = _historyMaxDays}) {
    if (history.length <= maxDays) return;
    final sortedKeys = history.keys.toList()
      ..sort((a, b) {
        final da = DateHelpers.parseYyyyMmDd(a) ?? DateTime(1970);
        final db = DateHelpers.parseYyyyMmDd(b) ?? DateTime(1970);
        return da.compareTo(db);
      });

    while (sortedKeys.length > maxDays) {
      final oldestKey = sortedKeys.removeAt(0);
      history.remove(oldestKey);
    }
  }

  static Future<void> _updateStreak(
    SharedPreferences prefs,
    String dayKey,
  ) async {
    final lastPushDay = prefs.getString(_keyLastPushupDate);
    var currentStreak = prefs.getInt(_keyCurrentStreak) ?? 0;

    if (lastPushDay == dayKey) {
      // Already counted for this day
    } else if (lastPushDay != null && _areConsecutiveDays(lastPushDay, dayKey)) {
      currentStreak += 1;
    } else {
      currentStreak = 1;
    }

    await prefs.setInt(_keyCurrentStreak, currentStreak);

    final bestStreak = prefs.getInt(_keyBestStreak) ?? 0;
    if (currentStreak > bestStreak) {
      await prefs.setInt(_keyBestStreak, currentStreak);
    }
    await prefs.setString(_keyLastPushupDate, dayKey);
  }

  static Future<void> _handleStreakResetIfMissedDay(
    SharedPreferences prefs,
    String newDayKey,
  ) async {
    final lastPushDay = prefs.getString(_keyLastPushupDate);
    if (lastPushDay == null) {
      await prefs.setInt(_keyCurrentStreak, 0);
      return;
    }

    final lastPushDate = DateHelpers.parseYyyyMmDd(lastPushDay);
    final newDayDate = DateHelpers.parseYyyyMmDd(newDayKey);
    if (lastPushDate == null || newDayDate == null) {
      await prefs.setInt(_keyCurrentStreak, 0);
      return;
    }

    final diff = newDayDate.difference(lastPushDate).inDays;
    if (diff > 1) {
      await prefs.setInt(_keyCurrentStreak, 0);
    }
  }

  static bool _areConsecutiveDays(String previous, String current) {
    final prevDate = DateHelpers.parseYyyyMmDd(previous);
    final currentDate = DateHelpers.parseYyyyMmDd(current);
    if (prevDate == null || currentDate == null) return false;
    return currentDate.difference(prevDate).inDays == 1;
  }

  static Future<List<DailyStats>> _getDailyStatsInternal(
    SharedPreferences prefs, {
    int days = 7,
  }) async {
    final history = await _loadHistory(prefs);
    final todayKey = _currentStatsDayKey(prefs);
    final todayDate =
        DateHelpers.parseYyyyMmDd(todayKey) ?? DateHelpers.midnightOf(DateHelpers.nowLocal());

    final result = <DailyStats>[];
    for (int i = days - 1; i >= 0; i--) {
      final date = todayDate.subtract(Duration(days: i));
      final key = DateHelpers.yyyymmdd(date);
      final entry = history[key];
      result.add(
        DailyStats(
          date: date,
          pushups: (entry?['pushups'] as int?) ?? 0,
          timeEarnedMinutes: (entry?['timeEarned'] as int?) ?? 0,
          timeUsedMinutes: (entry?['timeUsed'] as int?) ?? 0,
        ),
      );
    }
    return result;
  }

  static Future<void> _evaluateAchievements({
    required SharedPreferences prefs,
  }) async {
    final state = await _loadAchievementState(prefs);
    final context = await _buildAchievementContext(prefs);

    bool updated = false;
    for (final definition in _achievementDefinitions) {
      if (state.containsKey(definition.id)) {
        continue;
      }
      if (definition.unlockCondition(context)) {
        state[definition.id] = DateHelpers.nowLocal().toIso8601String();
        updated = true;
      }
    }

    if (updated) {
      await _saveAchievementState(prefs, state);
    }
  }

  static Future<_AchievementContext> _buildAchievementContext(
      SharedPreferences prefs) async {
    final dailyStats = await _getDailyStatsInternal(prefs, days: 7);
    final daysWithPushups =
        dailyStats.where((stats) => stats.pushups > 0).length;
    final todayPushups =
        dailyStats.isNotEmpty ? dailyStats.last.pushups : 0;

    return _AchievementContext(
      currentStreak: prefs.getInt(_keyCurrentStreak) ?? 0,
      bestStreak: prefs.getInt(_keyBestStreak) ?? 0,
      lifetimePushups: prefs.getInt(_keyLifetimePushups) ?? 0,
      lifetimeTimeEarnedMinutes: prefs.getInt(_keyLifetimeTimeEarned) ?? 0,
      bestSessionPushups: prefs.getInt(_keyMaxSessionPushups) ?? 0,
      daysWithPushupsLast7: daysWithPushups,
      todaysPushups: todayPushups,
    );
  }

  static Future<Map<String, dynamic>> _loadAchievementState(
      SharedPreferences prefs) async {
    final raw = prefs.getString(_keyAchievements);
    if (raw == null || raw.isEmpty) return {};
    final decoded = jsonDecode(raw);
    if (decoded is Map<String, dynamic>) {
      return decoded;
    }
    return {};
  }

  static Future<void> _saveAchievementState(
    SharedPreferences prefs,
    Map<String, dynamic> state,
  ) async {
    await prefs.setString(_keyAchievements, jsonEncode(state));
  }
}

class _AchievementDefinition {
  final String id;
  final String title;
  final String description;
  final String emoji;
  final bool Function(_AchievementContext context) unlockCondition;

  const _AchievementDefinition({
    required this.id,
    required this.title,
    required this.description,
    required this.emoji,
    required this.unlockCondition,
  });
}

class _AchievementContext {
  final int currentStreak;
  final int bestStreak;
  final int lifetimePushups;
  final int lifetimeTimeEarnedMinutes;
  final int bestSessionPushups;
  final int daysWithPushupsLast7;
  final int todaysPushups;

  const _AchievementContext({
    required this.currentStreak,
    required this.bestStreak,
    required this.lifetimePushups,
    required this.lifetimeTimeEarnedMinutes,
    required this.bestSessionPushups,
    required this.daysWithPushupsLast7,
    required this.todaysPushups,
  });
}

