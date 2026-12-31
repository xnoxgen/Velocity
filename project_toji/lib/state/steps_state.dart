import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

import '../data/models/step_record.dart';
import '../data/services/step_platform_service.dart';
import '../data/services/steps_storage_service.dart';

class StepsState extends ChangeNotifier {
  final StepsStorageService _storage;
  final StepPlatformService _platform;
  final DateTime Function() _now;

  late Map<String, StepDayRecord> _records;
  late int _dailyGoal;
  late bool _hasPromptedPermissions;
  int? _lastBootTotal;
  String? _lastBootDateKey;

  StepPermissionStatus _permissionStatus = const StepPermissionStatus();
  bool _isSyncingHealth = false;
  bool _isSensorActive = false;
  StreamSubscription<StepSensorEvent>? _sensorSub;

  StepsState(
    this._storage, {
    StepPlatformService? platformService,
    DateTime Function()? nowProvider,
  }) : _platform = platformService ?? StepPlatformService(),
       _now = nowProvider ?? DateTime.now {
    _records = _storage.loadRecords();
    _dailyGoal = _storage.loadDailyGoal();
    _lastBootTotal = _storage.loadLastBootTotal();
    _lastBootDateKey = _storage.loadLastBootDateKey();
    _hasPromptedPermissions = _storage.hasPromptedPermissions();
  }

  static String formatDateKey(DateTime dt) =>
      DateFormat('yyyy-MM-dd').format(dt);

  String get todayKey => formatDateKey(_now());

  int get dailyGoal => _dailyGoal;
  int get todaySteps => _records[todayKey]?.steps ?? 0;
  double get todayProgress =>
      (_dailyGoal > 0) ? (todaySteps / _dailyGoal).clamp(0.0, 1.0) : 0.0;
  int get remainingSteps => math.max(0, _dailyGoal - todaySteps);
  int get estimatedCalories => (todaySteps * 0.04).round();
  double get estimatedDistanceKm => todaySteps * 0.00075;

  StepPermissionStatus get permissionStatus => _permissionStatus;
  bool get hasPromptedPermissions => _hasPromptedPermissions;
  bool get isSyncingHealth => _isSyncingHealth;
  bool get isSensorActive => _isSensorActive;

  int get goalMetStreak {
    final today = DateTime(_now().year, _now().month, _now().day);
    int streak = 0;

    // Count today first if already met
    final todayRec = _records[formatDateKey(today)];
    if (todayRec != null && todayRec.steps >= todayRec.goal) {
      streak++;
    }

    // Count consecutive previous days meeting goal
    var cursor = today.subtract(const Duration(days: 1));
    while (true) {
      final rec = _records[formatDateKey(cursor)];
      if (rec != null && rec.steps >= rec.goal) {
        streak++;
        cursor = cursor.subtract(const Duration(days: 1));
      } else {
        break;
      }
    }
    return streak;
  }

  int getStepsForDate(DateTime date) {
    return _records[formatDateKey(date)]?.steps ?? 0;
  }

  List<StepDayRecord> get recentRecords {
    final list = _records.values.toList()
      ..sort((a, b) => b.dateKey.compareTo(a.dateKey));
    return list;
  }

  Future<void> initializePlatform({bool syncHealth = true}) async {
    _permissionStatus = await _platform.getPermissionStatus();
    if (_permissionStatus.stepsGranted) {
      await _startSensorTracking();
    }
    if (syncHealth && _permissionStatus.healthConnectGranted) {
      await syncHealthHistory(days: 14);
    }
    notifyListeners();
  }

  Future<void> markPermissionsPrompted() async {
    if (_hasPromptedPermissions) return;
    _hasPromptedPermissions = true;
    await _storage.setPromptedPermissions(true);
    notifyListeners();
  }

  Future<StepPermissionStatus> requestStepsPermission() async {
    _hasPromptedPermissions = true;
    await _storage.setPromptedPermissions(true);
    _permissionStatus = await _platform.requestStepsPermission();
    if (_permissionStatus.stepsGranted) {
      await _startSensorTracking();
    }
    notifyListeners();
    return _permissionStatus;
  }

  Future<StepPermissionStatus> requestHealthPermission() async {
    _hasPromptedPermissions = true;
    await _storage.setPromptedPermissions(true);
    _permissionStatus = await _platform.requestHealthPermission();
    if (_permissionStatus.healthConnectGranted) {
      await syncHealthHistory(days: 30);
    }
    notifyListeners();
    return _permissionStatus;
  }

  Future<StepPermissionStatus> requestAllPermissions() async {
    _hasPromptedPermissions = true;
    await _storage.setPromptedPermissions(true);
    _permissionStatus = await _platform.requestAllPermissions();
    if (_permissionStatus.stepsGranted) {
      await _startSensorTracking();
    }
    if (_permissionStatus.healthConnectGranted) {
      await syncHealthHistory(days: 30);
    }
    notifyListeners();
    return _permissionStatus;
  }

  Future<void> openAppSettings() => _platform.openAppSettings();

  Future<void> _startSensorTracking() async {
    final started = await _platform.startStepSensor();
    _isSensorActive = started;
    if (_sensorSub == null && started) {
      _sensorSub = _platform.stepEvents.listen(_onSensorEvent);
    }
  }

  Future<void> _onSensorEvent(StepSensorEvent event) async {
    final key = todayKey;
    if (event.isCounter) {
      final bootCount = event.value;
      if (_lastBootTotal == null ||
          _lastBootDateKey != key ||
          bootCount < _lastBootTotal!) {
        // First reading today or device rebooted: establish clean baseline
        _lastBootTotal = bootCount;
        _lastBootDateKey = key;
        await _storage.saveBootBaseline(bootCount, key);
        return;
      }

      final delta = bootCount - _lastBootTotal!;
      if (delta > 0) {
        _lastBootTotal = bootCount;
        _lastBootDateKey = key;
        await _storage.saveBootBaseline(bootCount, key);
        await addSteps(delta);
      }
    } else if (event.value > 0) {
      await addSteps(event.value);
    }
  }

  Future<void> syncHealthHistory({int days = 30}) async {
    if (_isSyncingHealth) return;
    _isSyncingHealth = true;
    notifyListeners();

    try {
      final healthStepsByDay = await _platform.readHealthStepsHistory(
        days: days,
      );
      bool changed = false;
      final now = _now();
      for (final entry in healthStepsByDay.entries) {
        final existing = _records[entry.key];
        final mergedSteps = math.max(existing?.steps ?? 0, entry.value);
        if (existing == null || mergedSteps > existing.steps) {
          _records[entry.key] = StepDayRecord(
            dateKey: entry.key,
            steps: mergedSteps,
            goal: existing?.goal ?? _dailyGoal,
            updatedAt: now,
          );
          changed = true;
        }
      }
      if (changed) {
        await _storage.saveRecords(_records);
      }
    } finally {
      _isSyncingHealth = false;
      notifyListeners();
    }
  }

  Future<void> addSteps(int delta) async {
    if (delta == 0) return;
    final current = todaySteps;
    await setStepsForDate(_now(), math.max(0, current + delta));
  }

  Future<void> setStepsForDate(DateTime date, int steps) async {
    final key = formatDateKey(date);
    final sanitized = steps.clamp(0, 500000);
    final existing = _records[key];
    _records[key] = StepDayRecord(
      dateKey: key,
      steps: sanitized,
      goal: existing?.goal ?? _dailyGoal,
      updatedAt: _now(),
    );
    await _storage.saveRecords(_records);
    notifyListeners();
  }

  Future<void> updateDailyGoal(int newGoal) async {
    final sanitized = newGoal.clamp(500, 100000);
    _dailyGoal = sanitized;
    await _storage.saveDailyGoal(sanitized);
    final existingToday = _records[todayKey];
    if (existingToday != null) {
      _records[todayKey] = existingToday.copyWith(
        goal: sanitized,
        updatedAt: _now(),
      );
      await _storage.saveRecords(_records);
    }
    notifyListeners();
  }

  /// Builds graph data points for the selected [StepsPeriod]:
  /// - [StepsPeriod.daily]: Last 14 days
  /// - [StepsPeriod.weekly]: Last 8 Monday-to-Sunday weeks
  /// - [StepsPeriod.monthly]: Last 12 calendar months
  /// - [StepsPeriod.yearly]: Last 5 calendar years
  List<StepChartPoint> getChartPoints(StepsPeriod period) {
    final now = _now();
    final today = DateTime(now.year, now.month, now.day);

    switch (period) {
      case StepsPeriod.daily:
        const dayCount = 14;
        return List.generate(dayCount, (idx) {
          final date = today.subtract(Duration(days: dayCount - 1 - idx));
          final key = formatDateKey(date);
          final steps = _records[key]?.steps ?? 0;
          return StepChartPoint(
            date: date,
            steps: steps,
            axisLabel: DateFormat('d').format(date),
            tooltipTitle: DateFormat('EEE, MMM d').format(date),
            isCurrent: idx == dayCount - 1,
          );
        });

      case StepsPeriod.weekly:
        const weekCount = 8;
        final currentWeekStart = today.subtract(
          Duration(days: today.weekday - DateTime.monday),
        );
        return List.generate(weekCount, (idx) {
          final weekStart = currentWeekStart.subtract(
            Duration(days: (weekCount - 1 - idx) * 7),
          );
          int sum = 0;
          for (int d = 0; d < 7; d++) {
            final day = weekStart.add(Duration(days: d));
            if (day.isAfter(today)) break;
            sum += _records[formatDateKey(day)]?.steps ?? 0;
          }
          final weekEnd = weekStart.add(const Duration(days: 6));
          return StepChartPoint(
            date: weekStart,
            steps: sum,
            axisLabel: DateFormat('M/d').format(weekStart),
            tooltipTitle:
                '${DateFormat('MMM d').format(weekStart)} – ${DateFormat('MMM d').format(weekEnd)}',
            isCurrent: idx == weekCount - 1,
          );
        });

      case StepsPeriod.monthly:
        const monthCount = 12;
        return List.generate(monthCount, (idx) {
          final offset = monthCount - 1 - idx;
          final monthStart = DateTime(today.year, today.month - offset, 1);
          final nextMonth = DateTime(monthStart.year, monthStart.month + 1, 1);
          final daysInMonth = nextMonth.difference(monthStart).inDays;
          int sum = 0;
          for (int d = 0; d < daysInMonth; d++) {
            final day = monthStart.add(Duration(days: d));
            if (day.isAfter(today)) break;
            sum += _records[formatDateKey(day)]?.steps ?? 0;
          }
          return StepChartPoint(
            date: monthStart,
            steps: sum,
            axisLabel: DateFormat('MMM').format(monthStart),
            tooltipTitle: DateFormat('MMMM yyyy').format(monthStart),
            isCurrent: idx == monthCount - 1,
          );
        });

      case StepsPeriod.yearly:
        const yearCount = 5;
        final startYear = today.year - (yearCount - 1);
        final yearlyTotals = <int, int>{};
        for (final rec in _records.values) {
          final dt = DateTime.tryParse(rec.dateKey);
          if (dt != null) {
            yearlyTotals[dt.year] = (yearlyTotals[dt.year] ?? 0) + rec.steps;
          }
        }
        return List.generate(yearCount, (idx) {
          final year = startYear + idx;
          return StepChartPoint(
            date: DateTime(year, 1, 1),
            steps: yearlyTotals[year] ?? 0,
            axisLabel: '$year',
            tooltipTitle: 'Year $year',
            isCurrent: year == today.year,
          );
        });
    }
  }

  double? getTargetValueForPeriod(StepsPeriod period) {
    switch (period) {
      case StepsPeriod.daily:
        return _dailyGoal.toDouble();
      case StepsPeriod.weekly:
        return _dailyGoal * 7.0;
      case StepsPeriod.monthly:
        return _dailyGoal * 30.0;
      case StepsPeriod.yearly:
        return null;
    }
  }

  int getTotalStepsForPeriod(StepsPeriod period) {
    final points = getChartPoints(period);
    return points.fold<int>(0, (sum, p) => sum + p.steps);
  }

  int getBestStepsForPeriod(StepsPeriod period) {
    final points = getChartPoints(period);
    if (points.isEmpty) return 0;
    return points.map((p) => p.steps).reduce(math.max);
  }

  int getAverageStepsPerBucket(StepsPeriod period) {
    final points = getChartPoints(period);
    if (points.isEmpty) return 0;
    final nonZero = points.where((p) => p.steps > 0).toList();
    if (nonZero.isEmpty) return 0;
    final total = nonZero.fold<int>(0, (sum, p) => sum + p.steps);
    return (total / nonZero.length).round();
  }

  @override
  void dispose() {
    _sensorSub?.cancel();
    _platform.stopStepSensor();
    super.dispose();
  }
}
