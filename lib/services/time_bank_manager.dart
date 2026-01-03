// TimeBankManager - manages time balance and daily reset
import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/date_helpers.dart';
import 'stats_service.dart';

class TimeBankManager {
  static const String _keyBalanceSeconds = 'time_balance_seconds';
  static const String _keyDailyLimit = 'daily_limit_minutes';
  static const String _keyLastResetDate = 'last_reset_date';
  static const String _keyDailyResetTime = 'daily_reset_time';
  static const String _keyPushupMinutesPerRep = 'pushup_minutes_per_rep';

  static final StreamController<int> _balanceController =
      StreamController<int>.broadcast();

  static Stream<int> get balanceStream => _balanceController.stream;

  // Initialize and check if daily reset is needed
  static Future<void> initialize() async {
    await _checkDailyReset();
    await refreshBalance();
  }

  // Force refresh of balance from disk and emit to stream
  static Future<void> refreshBalance() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    final seconds = prefs.getInt(_keyBalanceSeconds) ?? 0;
    _balanceController.add(seconds);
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

  // Set specific balance (used during onboarding)
  static Future<void> setBalanceMinutes(int minutes) async {
    final prefs = await SharedPreferences.getInstance();
    final seconds = minutes * 60;
    await prefs.setInt(_keyBalanceSeconds, seconds);
    _balanceController.add(seconds);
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
    final minutesInt = minutesToAdd.round();
    await addMinutes(minutesInt);

    // Track stats
    await StatsService.addPushups(pushupCount);
    await StatsService.addTimeEarned(minutesInt);
    await StatsService.recordPushupSession(pushupCount, minutesInt);
  }

  // Update balance from native side (source of truth)
  // Update balance from native side (source of truth)
  static Future<void> updateBalanceFromNative(int seconds) async {
    final prefs = await SharedPreferences.getInstance();
    
    // Calculate used time
    final oldSeconds = prefs.getInt(_keyBalanceSeconds) ?? seconds;
    if (seconds < oldSeconds) {
       final diff = oldSeconds - seconds;
       // Only count realistic usage jumps (e.g. < 60s at a time to filter resets)
       if (diff > 0 && diff < 300) {
           await StatsService.addTimeUsed(diff);
       }
    }
    
    await prefs.setInt(_keyBalanceSeconds, seconds);
    _balanceController.add(seconds);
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
    // return prefs.getDouble(_keyPushupMinutesPerRep) ?? 3.0; // Default: 1 pushup = 3 minutes
    return 2.0; // Constant: 1 pushup = 2 minutes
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

  // Reset/Add daily allowance (called at midnight or on first launch of day)
  static Future<void> resetToDailyLimit({DateTime? resetDateTime}) async {
    final prefs = await SharedPreferences.getInstance();
    
    // User requested specifically to "only add 30 mins"
    // We ignore the _keyDailyLimit derived from onboarding (which might be hours)
    // and strictly grant 30 minutes daily allowance.
    const int dailyAllowanceMinutes = 30;
    final int secondsToAdd = dailyAllowanceMinutes * 60;
    
    final currentSeconds = prefs.getInt(_keyBalanceSeconds) ?? 0;
    final newBalance = currentSeconds + secondsToAdd;
    
    await prefs.setInt(_keyBalanceSeconds, newBalance);
    
    final resetMoment = resetDateTime ?? DateHelpers.nowLocal();
    await prefs.setString(
      _keyLastResetDate,
      DateHelpers.yyyymmdd(resetMoment),
    );
    _balanceController.add(newBalance);
    // ignore: avoid_print
    print('[TimeBank] Added daily allowance: $dailyAllowanceMinutes minutes. New balance: ${newBalance / 60} mins');
  }

  // Check if daily reset is needed
  static Future<void> _checkDailyReset() async {
    final prefs = await SharedPreferences.getInstance();
    final resetTimeString = prefs.getString(_keyDailyResetTime) ?? '00:00';
    final hm = DateHelpers.parseHourMinute(resetTimeString);
    final now = DateHelpers.nowLocal();
    final latestResetMoment = DateHelpers.effectiveResetDateTime(
      now: now,
      resetHour: hm[0],
      resetMinute: hm[1],
    );
    final effectiveDate = DateHelpers.yyyymmdd(latestResetMoment);
    final lastReset = prefs.getString(_keyLastResetDate);

    if (lastReset == null || lastReset != effectiveDate) {
      await resetToDailyLimit(resetDateTime: latestResetMoment);
    }
  }

  /// Public helper to force a reset check (used when settings change).
  static Future<void> ensureDailyReset() async {
    await _checkDailyReset();
  }

  /// Returns the stored daily reset time as HH:mm (defaults to 00:00).
  static Future<String> getDailyResetTimeString() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyDailyResetTime) ?? '00:00';
  }

  /// Stores the daily reset time (HH:mm).
  static Future<void> setDailyResetTimeString(String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyDailyResetTime, value);
    await ensureDailyReset();
  }

  /// Returns the duration until the next reset moment.
  static Future<Duration> timeUntilNextReset() async {
    final prefs = await SharedPreferences.getInstance();
    final resetTimeString = prefs.getString(_keyDailyResetTime) ?? '00:00';
    final hm = DateHelpers.parseHourMinute(resetTimeString);
    final now = DateHelpers.nowLocal();
    final nextReset = DateHelpers.nextResetDateTime(
      now: now,
      resetHour: hm[0],
      resetMinute: hm[1],
    );
    return nextReset.difference(now);
  }

  // Dispose stream controller
  static void dispose() {
    _balanceController.close();
  }
}