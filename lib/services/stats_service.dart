// StatsService - tracks daily and weekly pushup statistics
import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';

class StatsService {
  static const String _keyDailyPushups = 'daily_pushups';
  static const String _keyDailyTimeEarned = 'daily_time_earned_minutes';
  static const String _keyDailyTimeUsed = 'daily_time_used_minutes';
  static const String _keyLastStatsDate = 'last_stats_date';
  static const String _keyWeeklyPushups = 'weekly_pushups'; // JSON string of 7 days

  // Get today's pushup count
  static Future<int> getTodayPushups() async {
    await _checkDailyReset();
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyDailyPushups) ?? 0;
  }

  // Add pushups to today's count
  static Future<void> addPushups(int count) async {
    await _checkDailyReset();
    final prefs = await SharedPreferences.getInstance();
    final current = await getTodayPushups();
    await prefs.setInt(_keyDailyPushups, current + count);
  }

  // Get today's time earned (in minutes)
  static Future<int> getTodayTimeEarned() async {
    await _checkDailyReset();
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyDailyTimeEarned) ?? 0;
  }

  // Add time earned today
  static Future<void> addTimeEarned(int minutes) async {
    await _checkDailyReset();
    final prefs = await SharedPreferences.getInstance();
    final current = await getTodayTimeEarned();
    await prefs.setInt(_keyDailyTimeEarned, current + minutes);
  }

  // Get today's time used (in minutes)
  static Future<int> getTodayTimeUsed() async {
    await _checkDailyReset();
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyDailyTimeUsed) ?? 0;
  }

  // Add time used today (in seconds, converted to minutes)
  static Future<void> addTimeUsed(int seconds) async {
    await _checkDailyReset();
    final prefs = await SharedPreferences.getInstance();
    final current = await getTodayTimeUsed();
    final minutesUsed = (seconds / 60).floor();
    await prefs.setInt(_keyDailyTimeUsed, current + minutesUsed);
  }
  
  // Reset today's stats (for reset button)
  static Future<void> resetTodayStats() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyDailyPushups, 0);
    await prefs.setInt(_keyDailyTimeEarned, 0);
    await prefs.setInt(_keyDailyTimeUsed, 0);
  }

  // Get weekly pushup data (last 7 days)
  static Future<List<int>> getWeeklyPushups() async {
    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString(_keyWeeklyPushups);
    if (json == null) {
      return List.filled(7, 0);
    }
    // Simple implementation: store as comma-separated values
    return json.split(',').map((e) => int.tryParse(e) ?? 0).toList();
  }

  // Update weekly data
  static Future<void> _updateWeeklyData() async {
    final prefs = await SharedPreferences.getInstance();
    final weekly = await getWeeklyPushups();
    final todayPushups = await getTodayPushups();
    
    // Shift array left and add today's count
    weekly.removeAt(0);
    weekly.add(todayPushups);
    
    await prefs.setString(_keyWeeklyPushups, weekly.join(','));
  }

  // Check if daily reset is needed
  static Future<void> _checkDailyReset() async {
    final prefs = await SharedPreferences.getInstance();
    final lastReset = prefs.getString(_keyLastStatsDate);
    final today = _getTodayDateString();
    
    if (lastReset == null || lastReset != today) {
      // Reset daily stats
      await prefs.setInt(_keyDailyPushups, 0);
      await prefs.setInt(_keyDailyTimeEarned, 0);
      await prefs.setInt(_keyDailyTimeUsed, 0);
      await prefs.setString(_keyLastStatsDate, today);
      
      // Update weekly data before resetting
      await _updateWeeklyData();
    }
  }

  // Helper to get today's date as string (YYYY-MM-DD)
  static String _getTodayDateString() {
    final now = DateTime.now();
    final mm = now.month.toString().padLeft(2, '0');
    final dd = now.day.toString().padLeft(2, '0');
    return '${now.year}-$mm-$dd';
  }

  // Get total pushups for the week
  static Future<int> getWeeklyTotalPushups() async {
    final weekly = await getWeeklyPushups();
    return weekly.fold<int>(0, (sum, count) => sum + count);
  }

  // Get active days (days with pushups > 0)
  static Future<int> getActiveDays() async {
    final weekly = await getWeeklyPushups();
    return weekly.where((count) => count > 0).length;
  }

  // Get daily average
  static Future<int> getDailyAverage() async {
    final weekly = await getWeeklyPushups();
    final total = weekly.fold(0, (sum, count) => sum + count);
    return total > 0 ? (total / weekly.length).round() : 0;
  }

  // Get streak (consecutive days with pushups)
  static Future<int> getStreak() async {
    final weekly = await getWeeklyPushups();
    int streak = 0;
    // Count from the end (most recent days)
    for (int i = weekly.length - 1; i >= 0; i--) {
      if (weekly[i] > 0) {
        streak++;
      } else {
        break;
      }
    }
    return streak;
  }
}

