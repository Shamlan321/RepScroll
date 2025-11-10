// TimeBankManager - manages time balance and daily reset
import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';
import 'stats_service.dart';

class TimeBankManager {
  static const String _keyBalanceSeconds = 'time_balance_seconds';
  static const String _keyDailyLimit = 'daily_limit_minutes';
  static const String _keyLastResetDate = 'last_reset_date';
  static const String _keyPushupMinutesPerRep = 'pushup_minutes_per_rep';

  static final StreamController<int> _balanceController =
      StreamController<int>.broadcast();

  static Stream<int> get balanceStream => _balanceController.stream;

  // Initialize and check if daily reset is needed
  static Future<void> initialize() async {
    await _checkDailyReset();
  }

  // Get current balance in seconds
  static Future<int> getBalanceSeconds() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyBalanceSeconds) ?? 0;
  }

  // Get current balance in minutes
  static Future<int> getBalanceMinutes() async {
    final seconds = await getBalanceSeconds();
    return (seconds / 60).floor();
  }

  // Add time from pushups
  static Future<void> addMinutes(int minutes) async {
    final prefs = await SharedPreferences.getInstance();
    final currentSeconds = await getBalanceSeconds();
    final newBalance = currentSeconds + (minutes * 60);
    await prefs.setInt(_keyBalanceSeconds, newBalance);
    _balanceController.add(newBalance);
    // ignore: avoid_print
    print('[TimeBank] Added $minutes minutes. New balance: ${newBalance ~/ 60} mins');
  }

  // Add time from pushup count using dynamic conversion rate
  static Future<void> addPushups(int pushupCount) async {
    final conversionRate = await getPushupMinutesPerRep();
    final minutesToAdd = pushupCount * conversionRate;
    await addMinutes(minutesToAdd.round());
    
    // Track stats
    await StatsService.addPushups(pushupCount);
    await StatsService.addTimeEarned(minutesToAdd.round());
  }

  // Deduct one second (called every second during Instagram usage)
  static Future<bool> deductSecond() async {
    final prefs = await SharedPreferences.getInstance();
    final currentSeconds = await getBalanceSeconds();
    if (currentSeconds <= 0) {
      return false; // No time left
    }
    final newBalance = currentSeconds - 1;
    await prefs.setInt(_keyBalanceSeconds, newBalance);
    _balanceController.add(newBalance);
    
    // Track time used (every 60 seconds = 1 minute)
    if (newBalance % 60 == 0) {
      await StatsService.addTimeUsed(60);
    }
    
    return true; // Time successfully deducted
  }

  // Get daily limit setting
  static Future<int> getDailyLimitMinutes() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyDailyLimit) ?? 30; // Default 30 minutes
  }

  // Set daily limit
  static Future<void> setDailyLimitMinutes(int minutes) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyDailyLimit, minutes);
  }

  // Get pushup conversion rate (minutes per pushup)
  static Future<double> getPushupMinutesPerRep() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getDouble(_keyPushupMinutesPerRep) ?? 0.167; // Default: 10 seconds = ~0.167 minutes
  }

  // Set pushup conversion rate (minutes per pushup)
  static Future<void> setPushupMinutesPerRep(double minutes) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_keyPushupMinutesPerRep, minutes);
  }

  // Convert pushups to minutes using current conversion rate
  static Future<int> convertPushupsToMinutes(int pushups) async {
    final conversionRate = await getPushupMinutesPerRep();
    return (pushups * conversionRate).round();
  }

  // Reset to daily limit (called at midnight or on first launch of day)
  static Future<void> resetToDailyLimit() async {
    final prefs = await SharedPreferences.getInstance();
    final dailyLimit = await getDailyLimitMinutes();
    await prefs.setInt(_keyBalanceSeconds, dailyLimit * 60);
    await prefs.setString(_keyLastResetDate, _getTodayDateString());
    _balanceController.add(dailyLimit * 60);
    // ignore: avoid_print
    print('[TimeBank] Reset to daily limit: $dailyLimit minutes');
  }

  // Check if daily reset is needed
  static Future<void> _checkDailyReset() async {
    final prefs = await SharedPreferences.getInstance();
    final lastReset = prefs.getString(_keyLastResetDate);
    final today = _getTodayDateString();
    if (lastReset == null || lastReset != today) {
      await resetToDailyLimit();
    }
  }

  // Helper to get today's date as string (YYYY-MM-DD)
  static String _getTodayDateString() {
    final now = DateTime.now();
    final mm = now.month.toString().padLeft(2, '0');
    final dd = now.day.toString().padLeft(2, '0');
    return '${now.year}-$mm-$dd';
  }

  // Dispose stream controller
  static void dispose() {
    _balanceController.close();
  }
}