import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/step_record.dart';

class StepsStorageService {
  static const String _recordsKey = 'toji_step_records_v1';
  static const String _dailyGoalKey = 'toji_step_daily_goal_v1';
  static const String _lastBootTotalKey = 'toji_step_last_boot_total_v1';
  static const String _lastBootDateKey = 'toji_step_last_boot_date_v1';
  static const String _promptedKey = 'toji_step_permissions_prompted_v1';

  final SharedPreferences _prefs;

  StepsStorageService(this._prefs);

  static Future<StepsStorageService> init() async {
    final prefs = await SharedPreferences.getInstance();
    return StepsStorageService(prefs);
  }

  Map<String, StepDayRecord> loadRecords() {
    final raw = _prefs.getString(_recordsKey);
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final result = <String, StepDayRecord>{};
      for (final entry in decoded.entries) {
        if (entry.value is Map<String, dynamic>) {
          final record = StepDayRecord.fromJson(
            entry.value as Map<String, dynamic>,
          );
          if (record.dateKey.isNotEmpty) {
            result[entry.key] = record;
          }
        }
      }
      return result;
    } catch (_) {
      return {};
    }
  }

  Future<void> saveRecords(Map<String, StepDayRecord> records) async {
    final map = <String, dynamic>{};
    for (final entry in records.entries) {
      map[entry.key] = entry.value.toJson();
    }
    await _prefs.setString(_recordsKey, jsonEncode(map));
  }

  int loadDailyGoal() {
    final val = _prefs.getInt(_dailyGoalKey);
    if (val == null || val < 500) return 10000;
    return val;
  }

  Future<void> saveDailyGoal(int goal) async {
    await _prefs.setInt(_dailyGoalKey, goal.clamp(500, 100000));
  }

  int? loadLastBootTotal() {
    return _prefs.getInt(_lastBootTotalKey);
  }

  String? loadLastBootDateKey() {
    return _prefs.getString(_lastBootDateKey);
  }

  Future<void> saveBootBaseline(int? bootTotal, String dateKey) async {
    if (bootTotal != null) {
      await _prefs.setInt(_lastBootTotalKey, bootTotal);
    }
    await _prefs.setString(_lastBootDateKey, dateKey);
  }

  bool hasPromptedPermissions() {
    return _prefs.getBool(_promptedKey) ?? false;
  }

  Future<void> setPromptedPermissions(bool value) async {
    await _prefs.setBool(_promptedKey, value);
  }
}
