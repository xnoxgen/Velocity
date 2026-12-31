import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../data/models/calendar_event_model.dart';
import '../../data/services/reminder_notification_service.dart';

class EventEditorSheet extends StatefulWidget {
  final CalendarEventModel? initialEvent;
  final DateTime initialDate;
  final Future<bool> Function(CalendarEventModel event) onSave;
  final Future<void> Function(String id)? onDelete;

  const EventEditorSheet({
    super.key,
    this.initialEvent,
    required this.initialDate,
    required this.onSave,
    this.onDelete,
  });

  @override
  State<EventEditorSheet> createState() => _EventEditorSheetState();
}

class _EventEditorSheetState extends State<EventEditorSheet> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _descCtrl;
  late DateTime _selectedDate;
  late TimeOfDay _selectedTime;
  late CalendarEventCategory _category;
  late bool _isAllDay;
  late bool _isNotificationEnabled;
  late bool _isAlarmEnabled;
  late int _advanceMinutes;
  late bool _repeatYearly;

  bool _notifPermGranted = true;
  bool _exactAlarmGranted = true;
  bool _saving = false;

  static const List<({int minutes, String label})> _advanceOptions = [
    (minutes: 0, label: 'At time'),
    (minutes: 5, label: '5m before'),
    (minutes: 10, label: '10m before'),
    (minutes: 15, label: '15m before'),
    (minutes: 30, label: '30m before'),
    (minutes: 60, label: '1h before'),
    (minutes: 1440, label: '1 day before'),
  ];

  @override
  void initState() {
    super.initState();
    final ev = widget.initialEvent;
    _titleCtrl = TextEditingController(text: ev?.title ?? '');
    _descCtrl = TextEditingController(text: ev?.description ?? '');

    if (ev != null) {
      _selectedDate = DateTime(
        ev.dateTime.year,
        ev.dateTime.month,
        ev.dateTime.day,
      );
      _selectedTime = TimeOfDay.fromDateTime(ev.dateTime);
      _category = ev.category;
      _isAllDay = ev.isAllDay;
      _isNotificationEnabled = ev.isNotificationEnabled;
      _isAlarmEnabled = ev.isAlarmEnabled;
      _advanceMinutes = ev.advanceMinutes;
      _repeatYearly = ev.repeatYearly;
    } else {
      _selectedDate = DateTime(
        widget.initialDate.year,
        widget.initialDate.month,
        widget.initialDate.day,
      );
      _selectedTime = const TimeOfDay(hour: 9, minute: 0);
      _category = CalendarEventCategory.important;
      _isAllDay = false;
      _isNotificationEnabled = true;
      _isAlarmEnabled = true;
      _advanceMinutes = 0;
      _repeatYearly = false;
    }

    _checkPermissions();
  }

  Future<void> _checkPermissions() async {
    final svc = ReminderNotificationService();
    final notif = await svc.areNotificationsEnabled();
    final exact = await svc.canScheduleExactAlarms();
    if (mounted) {
      setState(() {
        _notifPermGranted = notif;
        _exactAlarmGranted = exact;
      });
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: isDark
                ? const ColorScheme.dark(
                    primary: AppColors.gold,
                    onPrimary: AppColors.onGold,
                    surface: Color(0xFF141414),
                    onSurface: Colors.white,
                  )
                : const ColorScheme.light(
                    primary: AppColors.goldDark,
                    onPrimary: Colors.white,
                  ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && mounted) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _pickTime() async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: isDark
                ? const ColorScheme.dark(
                    primary: AppColors.gold,
                    onPrimary: AppColors.onGold,
                    surface: Color(0xFF141414),
                    onSurface: Colors.white,
                  )
                : const ColorScheme.light(
                    primary: AppColors.goldDark,
                    onPrimary: Colors.white,
                  ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && mounted) {
      setState(() => _selectedTime = picked);
    }
  }

  Future<void> _submit() async {
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a title for this date or event.')),
      );
      return;
    }

    setState(() => _saving = true);

    final dt = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _selectedTime.hour,
      _selectedTime.minute,
    );

    final now = DateTime.now();
    final existing = widget.initialEvent;
    final model = CalendarEventModel(
      id: existing?.id ?? 'cal_${now.microsecondsSinceEpoch}',
      title: title,
      description: _descCtrl.text.trim().isEmpty ? null : _descCtrl.text.trim(),
      dateTime: dt,
      isAllDay: _isAllDay,
      category: _category,
      isAlarmEnabled: _isNotificationEnabled && _isAlarmEnabled,
      isNotificationEnabled: _isNotificationEnabled,
      advanceMinutes: _advanceMinutes,
      repeatYearly: _repeatYearly,
      colorValue: _category == CalendarEventCategory.important
          ? AppColors.gold.toARGB32()
          : (existing?.colorValue ?? AppColors.gold.toARGB32()),
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );

    await widget.onSave(model);
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF111111) : AppColors.lightSurface;
    final cardBg = isDark
        ? const Color(0xFF181818)
        : AppColors.lightSurfaceElevated;
    final borderColor = isDark
        ? const Color(0xFF282828)
        : AppColors.lightBorder;
    final textPrimary = isDark
        ? AppColors.darkTextPrimary
        : AppColors.lightTextPrimary;
    final textMuted = isDark
        ? AppColors.darkTextSecondary
        : AppColors.lightTextSecondary;

    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final isEditing = widget.initialEvent != null;

    return Container(
      padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomInset),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: borderColor, width: 0.8)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: textMuted.withAlpha(80),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            Row(
              children: [
                Text(
                  isEditing
                      ? 'Edit Date / Event'
                      : 'Add Important Date / Event',
                  style: AppTypography.titleLarge.copyWith(
                    color: textPrimary,
                    fontWeight: FontWeight.w800,
                    fontSize: 19,
                  ),
                ),
                const Spacer(),
                if (isEditing && widget.onDelete != null)
                  IconButton(
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      color: AppColors.error,
                      size: 21,
                    ),
                    tooltip: 'Delete event',
                    onPressed: () async {
                      await widget.onDelete!(widget.initialEvent!.id);
                      if (context.mounted) Navigator.of(context).pop();
                    },
                  ),
              ],
            ),
            const SizedBox(height: 14),

            // Title input
            TextField(
              controller: _titleCtrl,
              textCapitalization: TextCapitalization.sentences,
              style: TextStyle(
                color: textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
              decoration: InputDecoration(
                hintText: 'Title (e.g. Exam, Birthday, Weigh-in)',
                hintStyle: TextStyle(color: textMuted.withAlpha(140)),
                filled: true,
                fillColor: cardBg,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: borderColor, width: 0.8),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: borderColor, width: 0.8),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: AppColors.gold,
                    width: 1.2,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),

            // Notes / description
            TextField(
              controller: _descCtrl,
              textCapitalization: TextCapitalization.sentences,
              maxLines: 2,
              style: TextStyle(color: textPrimary, fontSize: 13),
              decoration: InputDecoration(
                hintText: 'Notes or details (optional)',
                hintStyle: TextStyle(color: textMuted.withAlpha(140)),
                filled: true,
                fillColor: cardBg,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: borderColor, width: 0.8),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: borderColor, width: 0.8),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: AppColors.gold,
                    width: 1.2,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Category chips
            Text(
              'CATEGORY',
              style: AppTypography.labelSmall.copyWith(
                color: textMuted,
                letterSpacing: 1.0,
                fontSize: 10,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: CalendarEventCategory.values.map((cat) {
                final selected = _category == cat;
                return InkWell(
                  onTap: () => setState(() => _category = cat),
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? (isDark
                                ? const Color(0xFF1F1C14)
                                : AppColors.gold.withAlpha(28))
                          : cardBg,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: selected
                            ? AppColors.gold.withAlpha(130)
                            : borderColor,
                        width: 0.8,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          cat.icon,
                          size: 14,
                          color: selected ? AppColors.gold : textMuted,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          cat.label,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: selected
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: selected
                                ? (isDark
                                      ? AppColors.goldLight
                                      : AppColors.goldDark)
                                : textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),

            // Date & Time selectors
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: _pickDate,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: borderColor, width: 0.8),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.calendar_today_rounded,
                            size: 16,
                            color: AppColors.gold,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              DateFormat('EEE, MMM d, y').format(_selectedDate),
                              style: TextStyle(
                                color: textPrimary,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: InkWell(
                    onTap: _pickTime,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: borderColor, width: 0.8),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.access_time_rounded,
                            size: 16,
                            color: AppColors.gold,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _selectedTime.format(context),
                              style: TextStyle(
                                color: textPrimary,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          if (_isAllDay)
                            Text(
                              'Alert',
                              style: TextStyle(color: textMuted, fontSize: 10),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Toggles card (All day, Repeat yearly, Notification, Alarm)
            Material(
              color: cardBg,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: borderColor, width: 0.8),
              ),
              child: Column(
                children: [
                  SwitchListTile.adaptive(
                    dense: true,
                    title: Text(
                      'All-day important date',
                      style: TextStyle(
                        color: textPrimary,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      'Still triggers notification at selected alert time',
                      style: TextStyle(color: textMuted, fontSize: 11),
                    ),
                    value: _isAllDay,
                    activeTrackColor: AppColors.gold,
                    onChanged: (v) => setState(() => _isAllDay = v),
                  ),
                  Divider(height: 1, color: borderColor),
                  SwitchListTile.adaptive(
                    dense: true,
                    title: Text(
                      'Repeat every year',
                      style: TextStyle(
                        color: textPrimary,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      'Ideal for birthdays, anniversaries, annual milestones',
                      style: TextStyle(color: textMuted, fontSize: 11),
                    ),
                    value: _repeatYearly,
                    activeTrackColor: AppColors.gold,
                    onChanged: (v) => setState(() => _repeatYearly = v),
                  ),
                  Divider(height: 1, color: borderColor),
                  SwitchListTile.adaptive(
                    dense: true,
                    title: Text(
                      'Enable notification',
                      style: TextStyle(
                        color: textPrimary,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    value: _isNotificationEnabled,
                    activeTrackColor: AppColors.gold,
                    onChanged: (v) =>
                        setState(() => _isNotificationEnabled = v),
                  ),
                  if (_isNotificationEnabled) ...[
                    Divider(height: 1, color: borderColor),
                    SwitchListTile.adaptive(
                      dense: true,
                      title: Text(
                        'Alarm alert (high-priority sound)',
                        style: TextStyle(
                          color: textPrimary,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        'Uses Android alarm channel with high priority & vibration',
                        style: TextStyle(color: textMuted, fontSize: 11),
                      ),
                      value: _isAlarmEnabled,
                      activeTrackColor: AppColors.gold,
                      onChanged: (v) => setState(() => _isAlarmEnabled = v),
                    ),
                  ],
                ],
              ),
            ),

            if (_isNotificationEnabled) ...[
              const SizedBox(height: 14),
              Text(
                'ALERT TIMING',
                style: AppTypography.labelSmall.copyWith(
                  color: textMuted,
                  letterSpacing: 1.0,
                  fontSize: 10,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _advanceOptions.map((opt) {
                  final sel = _advanceMinutes == opt.minutes;
                  return InkWell(
                    onTap: () => setState(() => _advanceMinutes = opt.minutes),
                    borderRadius: BorderRadius.circular(18),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: sel
                            ? (isDark
                                  ? const Color(0xFF1F1C14)
                                  : AppColors.gold.withAlpha(28))
                            : cardBg,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: sel
                              ? AppColors.gold.withAlpha(130)
                              : borderColor,
                          width: 0.8,
                        ),
                      ),
                      child: Text(
                        opt.label,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: sel ? FontWeight.w700 : FontWeight.w500,
                          color: sel
                              ? (isDark
                                    ? AppColors.goldLight
                                    : AppColors.goldDark)
                              : textMuted,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],

            // Permission notice if missing
            if (_isNotificationEnabled &&
                (!_notifPermGranted || !_exactAlarmGranted)) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1A160E) : cardBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.gold.withAlpha(90),
                    width: 0.8,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.notifications_active_outlined,
                          size: 16,
                          color: AppColors.gold,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            !_notifPermGranted
                                ? 'Notification permission is required for event alerts.'
                                : 'Allow Exact Alarms so events trigger on the exact minute.',
                            style: TextStyle(
                              color: textPrimary,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        if (!_notifPermGranted)
                          TextButton(
                            onPressed: () async {
                              await ReminderNotificationService()
                                  .requestNotificationsPermission();
                              await _checkPermissions();
                            },
                            child: const Text('Allow Notifications'),
                          ),
                        if (!_exactAlarmGranted)
                          TextButton(
                            onPressed: () async {
                              await ReminderNotificationService()
                                  .requestExactAlarmsPermission();
                              await _checkPermissions();
                            },
                            child: const Text('Allow Exact Alarms'),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: _saving ? null : _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.gold,
                foregroundColor: AppColors.onGold,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                isEditing ? 'Update Event' : 'Save Event',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
