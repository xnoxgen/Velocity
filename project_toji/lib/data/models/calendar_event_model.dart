import 'package:flutter/material.dart';

enum CalendarEventCategory {
  important('Important', Icons.star_rounded),
  event('Event', Icons.event_rounded),
  birthday('Birthday', Icons.cake_rounded),
  deadline('Deadline', Icons.flag_rounded),
  workout('Workout', Icons.fitness_center_rounded);

  const CalendarEventCategory(this.label, this.icon);

  final String label;
  final IconData icon;

  static CalendarEventCategory fromName(String? raw) {
    return CalendarEventCategory.values.firstWhere(
      (c) => c.name == raw,
      orElse: () => CalendarEventCategory.event,
    );
  }
}

class CalendarEventModel {
  final String id;
  final String title;
  final String? description;
  final DateTime dateTime;
  final bool isAllDay;
  final CalendarEventCategory category;
  final bool isAlarmEnabled;
  final bool isNotificationEnabled;
  final int advanceMinutes;
  final bool repeatYearly;
  final int colorValue;
  final DateTime createdAt;
  final DateTime updatedAt;

  const CalendarEventModel({
    required this.id,
    required this.title,
    this.description,
    required this.dateTime,
    this.isAllDay = false,
    this.category = CalendarEventCategory.important,
    this.isAlarmEnabled = true,
    this.isNotificationEnabled = true,
    this.advanceMinutes = 0,
    this.repeatYearly = false,
    this.colorValue = 0xFFD4AF37,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Deterministic positive notification ID in the 200M..999M range so it
  /// never collides with ReminderModel IDs or GymMane supplement IDs.
  int get stableNotificationId => notificationIdFor(id);

  static int notificationIdFor(String eventId) {
    var hash = 0x811c9dc5;
    for (final unit in eventId.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0x7FFFFFFF;
    }
    return 200000000 + (hash % 700000000);
  }

  /// Next occurrence date/time relative to [from].
  /// If [repeatYearly] is true and this year's trigger has already passed,
  /// returns next year's occurrence.
  DateTime nextOccurrence(DateTime from) {
    if (!repeatYearly) return dateTime;
    var candidate = DateTime(
      from.year,
      dateTime.month,
      dateTime.day,
      dateTime.hour,
      dateTime.minute,
    );
    final trigger = candidate.subtract(Duration(minutes: advanceMinutes));
    if (!trigger.isAfter(from)) {
      candidate = DateTime(
        from.year + 1,
        dateTime.month,
        dateTime.day,
        dateTime.hour,
        dateTime.minute,
      );
    }
    return candidate;
  }

  bool occursOnDate(DateTime day) {
    if (repeatYearly) {
      return dateTime.month == day.month && dateTime.day == day.day;
    }
    return dateTime.year == day.year &&
        dateTime.month == day.month &&
        dateTime.day == day.day;
  }

  CalendarEventModel copyWith({
    String? id,
    String? title,
    String? description,
    bool clearDescription = false,
    DateTime? dateTime,
    bool? isAllDay,
    CalendarEventCategory? category,
    bool? isAlarmEnabled,
    bool? isNotificationEnabled,
    int? advanceMinutes,
    bool? repeatYearly,
    int? colorValue,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return CalendarEventModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: clearDescription ? null : (description ?? this.description),
      dateTime: dateTime ?? this.dateTime,
      isAllDay: isAllDay ?? this.isAllDay,
      category: category ?? this.category,
      isAlarmEnabled: isAlarmEnabled ?? this.isAlarmEnabled,
      isNotificationEnabled:
          isNotificationEnabled ?? this.isNotificationEnabled,
      advanceMinutes: advanceMinutes ?? this.advanceMinutes,
      repeatYearly: repeatYearly ?? this.repeatYearly,
      colorValue: colorValue ?? this.colorValue,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'dateTime': dateTime.toIso8601String(),
      'isAllDay': isAllDay,
      'category': category.name,
      'isAlarmEnabled': isAlarmEnabled,
      'isNotificationEnabled': isNotificationEnabled,
      'advanceMinutes': advanceMinutes,
      'repeatYearly': repeatYearly,
      'colorValue': colorValue,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory CalendarEventModel.fromJson(Map<String, dynamic> json) {
    final now = DateTime.now();
    return CalendarEventModel(
      id: json['id'] as String? ?? 'ev_${now.millisecondsSinceEpoch}',
      title: json['title'] as String? ?? 'Untitled Event',
      description: json['description'] as String?,
      dateTime: json['dateTime'] != null
          ? DateTime.tryParse(json['dateTime'] as String) ?? now
          : now,
      isAllDay: json['isAllDay'] as bool? ?? false,
      category: CalendarEventCategory.fromName(json['category'] as String?),
      isAlarmEnabled: json['isAlarmEnabled'] as bool? ?? true,
      isNotificationEnabled: json['isNotificationEnabled'] as bool? ?? true,
      advanceMinutes: json['advanceMinutes'] as int? ?? 0,
      repeatYearly: json['repeatYearly'] as bool? ?? false,
      colorValue: json['colorValue'] as int? ?? 0xFFD4AF37,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String) ?? now
          : now,
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'] as String) ?? now
          : now,
    );
  }
}
