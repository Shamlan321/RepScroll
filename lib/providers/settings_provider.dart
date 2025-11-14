import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/time_bank_manager.dart';
import '../services/stats_service.dart';

class SettingsProvider extends ChangeNotifier {
  SettingsProvider() {
    load();
  }

  int _dailyLimitMinutes = 1;
  double _pushupMinutesPerRep = 3.0; // Default: 1 pushup = 3 minutes
  bool _loading = true;
  TimeOfDay _dailyResetTime = const TimeOfDay(hour: 0, minute: 0);
  bool _pushNotificationsEnabled = true;
  bool _dailyRemindersEnabled = true;
  bool _streakAlertsEnabled = true;
  int _dailyPushupGoal = 50;

  static const String _keyPushupMinutesPerRep = 'pushup_minutes_per_rep';
  static const String _keyDailyResetTime = 'daily_reset_time';
  static const String _keyPushNotifications = 'notify_push';
  static const String _keyDailyReminders = 'notify_daily_reminders';
  static const String _keyStreakAlerts = 'notify_streak_alerts';
  static const String _keyDailyPushupGoal = 'daily_pushup_goal';

  int get dailyLimitMinutes => _dailyLimitMinutes;
  double get pushupMinutesPerRep => _pushupMinutesPerRep;
  bool get loading => _loading;
  TimeOfDay get dailyResetTime => _dailyResetTime;
  bool get pushNotificationsEnabled => _pushNotificationsEnabled;
  bool get dailyRemindersEnabled => _dailyRemindersEnabled;
  bool get streakAlertsEnabled => _streakAlertsEnabled;
  int get dailyPushupGoal => _dailyPushupGoal;

  Future<void> load() async {
    _loading = true;
    notifyListeners();
    await StatsService.ensureDailyStatsUpToDate();
    final minutes = await TimeBankManager.getDailyLimitMinutes();
    _dailyLimitMinutes = minutes;
    
    final prefs = await SharedPreferences.getInstance();
    _pushupMinutesPerRep =
        prefs.getDouble(_keyPushupMinutesPerRep) ?? 3.0;
    _dailyResetTime = _parseTimeOfDay(
      prefs.getString(_keyDailyResetTime) ?? '00:00',
    );
    _pushNotificationsEnabled =
        prefs.getBool(_keyPushNotifications) ?? true;
    _dailyRemindersEnabled =
        prefs.getBool(_keyDailyReminders) ?? true;
    _streakAlertsEnabled =
        prefs.getBool(_keyStreakAlerts) ?? true;
    _dailyPushupGoal = prefs.getInt(_keyDailyPushupGoal) ?? 50;
    
    _loading = false;
    notifyListeners();
  }

  Future<void> setDailyLimitMinutes(int minutes, {bool resetBalance = false}) async {
    _dailyLimitMinutes = minutes;
    notifyListeners();
    await TimeBankManager.setDailyLimitMinutes(minutes);
    if (resetBalance) {
      await TimeBankManager.resetToDailyLimit();
    }
    notifyListeners();
  }

  Future<void> setPushupMinutesPerRep(double minutes) async {
    _pushupMinutesPerRep = minutes;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_keyPushupMinutesPerRep, minutes);
  }

  Future<void> setDailyResetTime(TimeOfDay time) async {
    _dailyResetTime = time;
    notifyListeners();
    final formatted = _formatTimeOfDay(time);
    await TimeBankManager.setDailyResetTimeString(formatted);
    await StatsService.ensureDailyStatsUpToDate();
  }

  Future<void> setPushNotificationsEnabled(bool value) async {
    _pushNotificationsEnabled = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyPushNotifications, value);
  }

  Future<void> setDailyRemindersEnabled(bool value) async {
    _dailyRemindersEnabled = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyDailyReminders, value);
  }

  Future<void> setStreakAlertsEnabled(bool value) async {
    _streakAlertsEnabled = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyStreakAlerts, value);
  }

  Future<void> setDailyPushupGoal(int goal) async {
    _dailyPushupGoal = goal;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyDailyPushupGoal, goal);
  }

  static TimeOfDay _parseTimeOfDay(String value) {
    final parts = value.split(':');
    if (parts.length != 2) {
      return const TimeOfDay(hour: 0, minute: 0);
    }
    final hour = int.tryParse(parts[0]) ?? 0;
    final minute = int.tryParse(parts[1]) ?? 0;
    return TimeOfDay(
      hour: hour.clamp(0, 23),
      minute: minute.clamp(0, 59),
    );
  }

  static String _formatTimeOfDay(TimeOfDay time) {
    final h = time.hour.toString().padLeft(2, '0');
    final m = time.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
}