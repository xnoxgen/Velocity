import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/section_animated_background.dart';
import '../../data/models/calendar_event_model.dart';
import '../../data/services/reminder_notification_service.dart';
import '../../state/calendar_state.dart';
import 'event_editor_sheet.dart';

class CalendarScreen extends StatefulWidget {
  final CalendarState calendarState;
  final bool isActive;

  const CalendarScreen({
    super.key,
    required this.calendarState,
    this.isActive = true,
  });

  @override
  State<CalendarScreen> createState() => CalendarScreenState();
}

class CalendarScreenState extends State<CalendarScreen> {
  void openEventEditor([CalendarEventModel? event, DateTime? date]) {
    _openEventEditor(event: event, date: date);
  }

  Future<void> _openEventEditor({
    CalendarEventModel? event,
    DateTime? date,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => EventEditorSheet(
        initialEvent: event,
        initialDate: date ?? widget.calendarState.selectedDate,
        onSave: (saved) async {
          final ok = event == null
              ? await widget.calendarState.addEvent(saved)
              : await widget.calendarState.updateEvent(saved);
          return ok;
        },
        onDelete: event == null
            ? null
            : (id) => widget.calendarState.deleteEvent(id),
      ),
    );
  }

  Future<void> _showNotificationStatusSheet() async {
    final svc = ReminderNotificationService();
    final notifOk = await svc.areNotificationsEnabled();
    final exactOk = await svc.canScheduleExactAlarms();
    if (!mounted) return;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF121212) : AppColors.lightSurface;
    final borderColor = isDark
        ? const Color(0xFF282828)
        : AppColors.lightBorder;
    final textPrimary = isDark
        ? AppColors.darkTextPrimary
        : AppColors.lightTextPrimary;
    final textMuted = isDark
        ? AppColors.darkTextSecondary
        : AppColors.lightTextSecondary;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: bg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Calendar Alarms & Alerts',
              style: AppTypography.titleLarge.copyWith(
                color: textPrimary,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Ensure Android permissions are enabled so scheduled important dates and alarms ring on time.',
              style: TextStyle(color: textMuted, fontSize: 12.5),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF181818)
                    : AppColors.lightSurfaceElevated,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: borderColor, width: 0.8),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Icon(
                        notifOk
                            ? Icons.check_circle_outline_rounded
                            : Icons.error_outline_rounded,
                        color: notifOk ? AppColors.success : AppColors.error,
                        size: 18,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Notifications: ${notifOk ? 'Allowed' : 'Not allowed'}',
                          style: TextStyle(
                            color: textPrimary,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      if (!notifOk)
                        TextButton(
                          onPressed: () async {
                            Navigator.of(ctx).pop();
                            await svc.requestNotificationsPermission();
                          },
                          child: const Text('Grant'),
                        ),
                    ],
                  ),
                  const Divider(height: 16),
                  Row(
                    children: [
                      Icon(
                        exactOk
                            ? Icons.alarm_on_rounded
                            : Icons.alarm_off_rounded,
                        color: exactOk ? AppColors.success : AppColors.gold,
                        size: 18,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Exact Alarms: ${exactOk ? 'Available' : 'Restricted'}',
                          style: TextStyle(
                            color: textPrimary,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      if (!exactOk)
                        TextButton(
                          onPressed: () async {
                            Navigator.of(ctx).pop();
                            await svc.requestExactAlarmsPermission();
                          },
                          child: const Text('Allow'),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatAdvance(int mins) {
    if (mins <= 0) return 'At time';
    if (mins >= 1440) {
      final d = (mins / 1440).round();
      return '${d}d before';
    }
    if (mins >= 60 && mins % 60 == 0) {
      return '${mins ~/ 60}h before';
    }
    return '${mins}m before';
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.darkBackground : AppColors.lightBackground;
    final cardBg = isDark ? const Color(0xFF141414) : AppColors.lightSurface;
    final borderColor = isDark
        ? AppColors.darkBorder.withAlpha(150)
        : AppColors.lightBorder;
    final textPrimary = isDark
        ? AppColors.darkTextPrimary
        : AppColors.lightTextPrimary;
    final textMuted = isDark
        ? AppColors.darkTextSecondary
        : AppColors.lightTextSecondary;

    return ListenableBuilder(
      listenable: widget.calendarState,
      builder: (context, _) {
        final state = widget.calendarState;
        final focused = state.focusedMonth;
        final selected = state.selectedDate;
        final dayEvents = state.eventsForDay(selected);
        final upcoming = state.upcomingEvents(limit: 5);
        final today = DateTime.now();

        return Scaffold(
          backgroundColor: bg,
          body: SectionAnimatedBackground(
            isActive: widget.isActive,
            child: SafeArea(
              bottom: false,
              child: Column(
                children: [
                  // Header
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 16, 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'IMPORTANT DATES & ALARMS',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.labelSmall.copyWith(
                                  letterSpacing: 1.4,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.gold.withAlpha(200),
                                  fontSize: 10.5,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'Calendar',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.displayMedium.copyWith(
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.6,
                                  color: textPrimary,
                                  fontSize: 26,
                                ),
                              ),
                            ],
                          ),
                        ),
                        InkWell(
                          onTap: state.goToToday,
                          borderRadius: BorderRadius.circular(18),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF1A1710)
                                  : AppColors.gold.withAlpha(24),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: AppColors.gold.withAlpha(90),
                                width: 0.8,
                              ),
                            ),
                            child: Text(
                              'Today',
                              style: AppTypography.labelSmall.copyWith(
                                color: isDark
                                    ? AppColors.goldLight
                                    : AppColors.goldDark,
                                fontWeight: FontWeight.w700,
                                fontSize: 11.5,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        IconButton(
                          icon: const Icon(Icons.alarm_rounded, size: 20),
                          color: textMuted,
                          tooltip: 'Alarm & Notification Permissions',
                          onPressed: _showNotificationStatusSheet,
                        ),
                      ],
                    ),
                  ),

                  // Category quick filter pills
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      children: [
                        _filterPill(
                          label: 'All',
                          selected: state.categoryFilter == null,
                          onTap: () => state.setCategoryFilter(null),
                          isDark: isDark,
                          borderColor: borderColor,
                          textMuted: textMuted,
                        ),
                        ...CalendarEventCategory.values.map(
                          (c) => _filterPill(
                            label: c.label,
                            selected: state.categoryFilter == c,
                            onTap: () => state.setCategoryFilter(c),
                            isDark: isDark,
                            borderColor: borderColor,
                            textMuted: textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),

                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 2, 20, 96),
                      children: [
                        // Monthly Calendar Card
                        Container(
                          padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
                          decoration: BoxDecoration(
                            color: cardBg,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: borderColor, width: 0.8),
                          ),
                          child: Column(
                            children: [
                              // Month navigation header
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  IconButton(
                                    icon: const Icon(
                                      Icons.chevron_left_rounded,
                                      size: 22,
                                    ),
                                    color: textMuted,
                                    onPressed: state.previousMonth,
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  Text(
                                    DateFormat('MMMM yyyy').format(focused),
                                    style: AppTypography.titleMedium.copyWith(
                                      color: textPrimary,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15,
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.chevron_right_rounded,
                                      size: 22,
                                    ),
                                    color: textMuted,
                                    onPressed: state.nextMonth,
                                    visualDensity: VisualDensity.compact,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),

                              // Weekday labels (Mon - Sun)
                              Row(
                                children:
                                    const ['M', 'T', 'W', 'T', 'F', 'S', 'S']
                                        .map(
                                          (d) => Expanded(
                                            child: Center(
                                              child: Text(
                                                d,
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w600,
                                                  color:
                                                      AppColors.darkTextMuted,
                                                ),
                                              ),
                                            ),
                                          ),
                                        )
                                        .toList(),
                              ),
                              const SizedBox(height: 8),

                              _buildMonthGrid(
                                focusedMonth: focused,
                                selectedDate: selected,
                                today: today,
                                state: state,
                                isDark: isDark,
                                textPrimary: textPrimary,
                                textMuted: textMuted,
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 18),

                        // Selected date agenda header
                        Row(
                          children: [
                            Text(
                              DateFormat('EEEE, MMM d').format(selected),
                              style: AppTypography.titleMedium.copyWith(
                                color: textPrimary,
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                              ),
                            ),
                            const Spacer(),
                            TextButton.icon(
                              onPressed: () => _openEventEditor(date: selected),
                              icon: const Icon(Icons.add_rounded, size: 17),
                              label: const Text('Add'),
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.gold,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),

                        if (dayEvents.isEmpty)
                          Container(
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: cardBg,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: borderColor,
                                width: 0.8,
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.event_note_rounded,
                                  size: 20,
                                  color: textMuted.withAlpha(150),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    'No events on this day. Tap Add to set an important date or alarm.',
                                    style: TextStyle(
                                      color: textMuted,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          ...dayEvents.map(
                            (ev) => _buildEventCard(
                              ev,
                              isDark: isDark,
                              cardBg: cardBg,
                              borderColor: borderColor,
                              textPrimary: textPrimary,
                              textMuted: textMuted,
                            ),
                          ),

                        if (upcoming.isNotEmpty) ...[
                          const SizedBox(height: 20),
                          Text(
                            'UPCOMING SCHEDULE',
                            style: AppTypography.labelSmall.copyWith(
                              color: textMuted,
                              letterSpacing: 1.2,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 10),
                          ...upcoming.map(
                            (ev) => _buildEventCard(
                              ev,
                              showDate: true,
                              isDark: isDark,
                              cardBg: cardBg,
                              borderColor: borderColor,
                              textPrimary: textPrimary,
                              textMuted: textMuted,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          floatingActionButton: FloatingActionButton.extended(
            backgroundColor: AppColors.gold,
            foregroundColor: AppColors.onGold,
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(28),
            ),
            icon: const Icon(Icons.add_alarm_rounded),
            label: const Text(
              'Add Event',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            onPressed: () => _openEventEditor(date: selected),
          ),
        );
      },
    );
  }

  Widget _filterPill({
    required String label,
    required bool selected,
    required VoidCallback onTap,
    required bool isDark,
    required Color borderColor,
    required Color textMuted,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: selected
                ? (isDark
                      ? const Color(0xFF1F1C14)
                      : AppColors.gold.withAlpha(28))
                : (isDark ? const Color(0xFF121212) : Colors.white),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? AppColors.gold.withAlpha(120) : borderColor,
              width: 0.8,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected
                  ? (isDark ? AppColors.goldLight : AppColors.goldDark)
                  : textMuted,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMonthGrid({
    required DateTime focusedMonth,
    required DateTime selectedDate,
    required DateTime today,
    required CalendarState state,
    required bool isDark,
    required Color textPrimary,
    required Color textMuted,
  }) {
    final firstOfMonth = DateTime(focusedMonth.year, focusedMonth.month, 1);
    final leadingBlanks = (firstOfMonth.weekday - DateTime.monday) % 7;
    final daysInMonth = DateUtils.getDaysInMonth(
      focusedMonth.year,
      focusedMonth.month,
    );
    final totalCells = ((leadingBlanks + daysInMonth + 6) ~/ 7) * 7;

    final rows = <Widget>[];
    for (var start = 0; start < totalCells; start += 7) {
      final rowCells = <Widget>[];
      for (var i = 0; i < 7; i++) {
        final idx = start + i;
        final dayNum = idx - leadingBlanks + 1;
        if (dayNum < 1 || dayNum > daysInMonth) {
          rowCells.add(const Expanded(child: SizedBox(height: 44)));
          continue;
        }

        final date = DateTime(focusedMonth.year, focusedMonth.month, dayNum);
        final isSelected = _isSameDay(date, selectedDate);
        final isToday = _isSameDay(date, today);
        final dayEvents = state.eventsForDay(date);
        final hasImportantOrAlarm = state.hasAlarmOrImportantOn(date);

        rowCells.add(
          Expanded(
            child: InkWell(
              onTap: () => state.selectDate(date),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                height: 44,
                margin: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.gold
                      : (isToday
                            ? (isDark
                                  ? const Color(0xFF1A1710)
                                  : AppColors.gold.withAlpha(24))
                            : Colors.transparent),
                  borderRadius: BorderRadius.circular(12),
                  border: isToday && !isSelected
                      ? Border.all(
                          color: AppColors.gold.withAlpha(140),
                          width: 1,
                        )
                      : null,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '$dayNum',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: isSelected || isToday
                            ? FontWeight.w800
                            : FontWeight.w500,
                        color: isSelected
                            ? AppColors.onGold
                            : (isToday ? AppColors.gold : textPrimary),
                      ),
                    ),
                    const SizedBox(height: 2),
                    if (dayEvents.isNotEmpty)
                      Container(
                        width: 5,
                        height: 5,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isSelected
                              ? AppColors.onGold
                              : (hasImportantOrAlarm
                                    ? AppColors.gold
                                    : textMuted),
                        ),
                      )
                    else
                      const SizedBox(height: 5),
                  ],
                ),
              ),
            ),
          ),
        );
      }
      rows.add(Row(children: rowCells));
    }

    return Column(children: rows);
  }

  Widget _buildEventCard(
    CalendarEventModel ev, {
    bool showDate = false,
    required bool isDark,
    required Color cardBg,
    required Color borderColor,
    required Color textPrimary,
    required Color textMuted,
  }) {
    final isImportant = ev.category == CalendarEventCategory.important;
    final nextOcc = ev.nextOccurrence(
      DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day),
    );
    final timeStr = ev.isAllDay
        ? 'All day'
        : DateFormat('hh:mm a').format(ev.dateTime);
    final dateLabel = showDate
        ? '${DateFormat('EEE, MMM d').format(nextOcc)} · $timeStr'
        : timeStr;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isImportant || ev.isAlarmEnabled
              ? AppColors.gold.withAlpha(80)
              : borderColor,
          width: 0.8,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _openEventEditor(event: ev),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF1D1A12)
                      : AppColors.gold.withAlpha(24),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(ev.category.icon, size: 18, color: AppColors.gold),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ev.title,
                      style: AppTypography.bodyMedium.copyWith(
                        color: textPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 14.5,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Wrap(
                      spacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          dateLabel,
                          style: TextStyle(color: textMuted, fontSize: 12),
                        ),
                        if (ev.isNotificationEnabled || ev.isAlarmEnabled)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                ev.isAlarmEnabled
                                    ? Icons.alarm_on_rounded
                                    : Icons.notifications_none_rounded,
                                size: 12,
                                color: AppColors.gold,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                '${ev.isAlarmEnabled ? 'Alarm' : 'Alert'} · ${_formatAdvance(ev.advanceMinutes)}',
                                style: const TextStyle(
                                  color: AppColors.gold,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        if (ev.repeatYearly)
                          Text(
                            '· Yearly',
                            style: TextStyle(
                              color: textMuted,
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                      ],
                    ),
                    if (ev.description != null &&
                        ev.description!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        ev.description!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: textMuted.withAlpha(180),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
                color: textMuted,
                tooltip: 'Delete event',
                onPressed: () => widget.calendarState.deleteEvent(ev.id),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
