import 'package:flutter/foundation.dart';

import '../data/models/calendar_event_model.dart';
import '../data/services/calendar_storage_service.dart';
import '../data/services/reminder_notification_service.dart';

class CalendarState extends ChangeNotifier {
  final CalendarStorageService? _storage;
  final ReminderNotificationService _notifications;

  List<CalendarEventModel> _events = [];
  DateTime _selectedDate = _dayOnly(DateTime.now());
  DateTime _focusedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  CalendarEventCategory? _categoryFilter;

  CalendarState(
    this._storage, {
    ReminderNotificationService? notificationService,
  }) : _notifications = notificationService ?? ReminderNotificationService() {
    _events = _storage?.loadEvents() ?? [];
  }

  static DateTime _dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  List<CalendarEventModel> get events => List.unmodifiable(_events);
  DateTime get selectedDate => _selectedDate;
  DateTime get focusedMonth => _focusedMonth;
  CalendarEventCategory? get categoryFilter => _categoryFilter;

  void selectDate(DateTime day) {
    final normalized = _dayOnly(day);
    _selectedDate = normalized;
    _focusedMonth = DateTime(normalized.year, normalized.month);
    notifyListeners();
  }

  void setFocusedMonth(DateTime month) {
    _focusedMonth = DateTime(month.year, month.month);
    notifyListeners();
  }

  void previousMonth() {
    _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month - 1);
    notifyListeners();
  }

  void nextMonth() {
    _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month + 1);
    notifyListeners();
  }

  void goToToday() {
    final now = _dayOnly(DateTime.now());
    _selectedDate = now;
    _focusedMonth = DateTime(now.year, now.month);
    notifyListeners();
  }

  void setCategoryFilter(CalendarEventCategory? category) {
    _categoryFilter = _categoryFilter == category ? null : category;
    notifyListeners();
  }

  List<CalendarEventModel> eventsForDay(DateTime day) {
    final list = _events.where((e) {
      if (_categoryFilter != null && e.category != _categoryFilter) {
        return false;
      }
      return e.occursOnDate(day);
    }).toList();
    list.sort((a, b) {
      final aMins = a.dateTime.hour * 60 + a.dateTime.minute;
      final bMins = b.dateTime.hour * 60 + b.dateTime.minute;
      return aMins.compareTo(bMins);
    });
    return list;
  }

  bool hasAlarmOrImportantOn(DateTime day) {
    return _events.any(
      (e) =>
          e.occursOnDate(day) &&
          (e.isAlarmEnabled || e.category == CalendarEventCategory.important),
    );
  }

  List<CalendarEventModel> upcomingEvents({int limit = 6}) {
    final now = DateTime.now();
    final startOfToday = _dayOnly(now);
    final candidates = <({CalendarEventModel event, DateTime occurrence})>[];

    for (final e in _events) {
      if (_categoryFilter != null && e.category != _categoryFilter) continue;
      final occ = e.nextOccurrence(startOfToday);
      if (!occ.isBefore(startOfToday)) {
        candidates.add((event: e, occurrence: occ));
      }
    }

    candidates.sort((a, b) => a.occurrence.compareTo(b.occurrence));
    return candidates.take(limit).map((c) => c.event).toList();
  }

  CalendarEventModel? getById(String id) {
    final idx = _events.indexWhere((e) => e.id == id);
    return idx == -1 ? null : _events[idx];
  }

  Future<bool> addEvent(CalendarEventModel event) async {
    _events.add(event);
    await _storage?.saveEvents(_events);
    notifyListeners();

    if (event.isNotificationEnabled || event.isAlarmEnabled) {
      return await _notifications.scheduleCalendarEvent(event);
    }
    return true;
  }

  Future<bool> updateEvent(CalendarEventModel updated) async {
    final idx = _events.indexWhere((e) => e.id == updated.id);
    if (idx != -1) {
      await _notifications.cancelCalendarEvent(_events[idx]);
      _events[idx] = updated;
    } else {
      _events.add(updated);
    }
    await _storage?.saveEvents(_events);
    notifyListeners();

    if (updated.isNotificationEnabled || updated.isAlarmEnabled) {
      return await _notifications.scheduleCalendarEvent(updated);
    }
    return true;
  }

  Future<void> deleteEvent(String id) async {
    final idx = _events.indexWhere((e) => e.id == id);
    if (idx == -1) return;
    final target = _events[idx];
    await _notifications.cancelCalendarEvent(target);
    _events.removeAt(idx);
    await _storage?.saveEvents(_events);
    notifyListeners();
  }

  Future<void> rescheduleAll() async {
    await _notifications.rescheduleAllCalendarEvents(_events);
  }
}
