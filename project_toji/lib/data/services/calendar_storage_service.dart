import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/calendar_event_model.dart';

class CalendarStorageService {
  static const String _keyEvents = 'toji_calendar_events_v1';

  final SharedPreferences _prefs;

  CalendarStorageService._(this._prefs);

  static Future<CalendarStorageService> init() async {
    final prefs = await SharedPreferences.getInstance();
    return CalendarStorageService._(prefs);
  }

  List<CalendarEventModel> loadEvents() {
    final raw = _prefs.getString(_keyEvents);
    if (raw == null || raw.isEmpty) {
      return [];
    }
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map(
            (item) => CalendarEventModel.fromJson(item as Map<String, dynamic>),
          )
          .toList();
    } catch (e) {
      debugPrint('Error loading calendar events: $e');
      return [];
    }
  }

  Future<void> saveEvents(List<CalendarEventModel> events) async {
    try {
      final encoded = jsonEncode(events.map((e) => e.toJson()).toList());
      await _prefs.setString(_keyEvents, encoded);
    } catch (e) {
      debugPrint('Error saving calendar events: $e');
    }
  }
}
