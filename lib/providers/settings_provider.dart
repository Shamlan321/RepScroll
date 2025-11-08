import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/time_bank_manager.dart';
import '../utils/constants.dart';

class SettingsProvider extends ChangeNotifier {
  SettingsProvider() {
    load();
  }

  int _dailyLimitMinutes = 30;
  double _pushupMinutesPerRep = 0.167; // Default: 10 seconds = ~0.167 minutes
  bool _loading = true;

  int get dailyLimitMinutes => _dailyLimitMinutes;
  double get pushupMinutesPerRep => _pushupMinutesPerRep;
  bool get loading => _loading;

  Future<void> load() async {
    _loading = true;
    notifyListeners();
    final minutes = await TimeBankManager.getDailyLimitMinutes();
    _dailyLimitMinutes = minutes;
    
    final prefs = await SharedPreferences.getInstance();
    _pushupMinutesPerRep = prefs.getDouble('pushup_minutes_per_rep') ?? 0.167;
    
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
    await prefs.setDouble('pushup_minutes_per_rep', minutes);
  }
}