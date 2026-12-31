import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../l10n/l10n.dart';
import '../models/exercise.dart';
import '../models/workout.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'day_off_sheet.dart';
import 'svg_icon.dart';
import 'ui_kit.dart';

/// Displays Monday-Sunday day selection, exact day-wise workout exercises with
/// independent checkboxes, daily progress bar, additional activities, and
/// manual Completed / Rest / Select Muscle controls inside the Gym dashboard.
class WeeklyScheduleCard extends StatefulWidget {
  const WeeklyScheduleCard({super.key});

  @override
  State<WeeklyScheduleCard> createState() => _WeeklyScheduleCardState();
}

class _WeeklyScheduleCardState extends State<WeeklyScheduleCard> {
  late int _selectedIndex = fit.todayIndex;

  String _focusLabel(int weekday, Routine? routine, bool isRest) {
    if (isRest || routine == null) return 'Rest';
    if (routine.focus.isNotEmpty) return routine.focus;
    return switch (weekday) {
      DateTime.monday => 'Legs',
      DateTime.tuesday => 'Chest',
      DateTime.wednesday => 'Shoulders',
      DateTime.thursday => 'Back',
      DateTime.friday => 'Biceps & Triceps',
      DateTime.saturday => 'Cardio',
      _ => 'Rest',
    };
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: fit,
      builder: (context, _) => _buildCard(context),
    );
  }

  Widget _buildCard(BuildContext context) {
    final gc = context.gc;
    final idx = _selectedIndex.clamp(0, 6);
    final selectedWeekday = fit.weekdayAt(idx);
    final selectedDate = fit.dateForWeekday(idx);
    final routines = fit.routinesOn(selectedDate);
    final routine = routines.isNotEmpty ? routines.first : null;
    final dayOffReason = fit.dayOffOn(selectedDate);
    final hasSession = fit.isSessionDay(idx);
    final isCompleted = fit.isDayCompletedOn(selectedDate);
    final isRest =
        !isCompleted &&
        (dayOffReason == 'rest' ||
            (routine == null && dayOffReason == null) ||
            dayOffReason != null);
    final progress = fit.routineDayProgress(selectedDate, routine);
    final dayTitle =
        '${titleCase(t.weekday(selectedWeekday))} · ${_focusLabel(selectedWeekday, routine, isRest && routine == null)}';

    return SoftCard(
      radius: 22,
      borderColor: Colors.transparent,
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top Mon-Sun selector strip
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [for (int i = 0; i < 7; i++) _dayChip(context, gc, i)],
          ),
          const SizedBox(height: 16),
          Divider(height: 1, color: gc.border.withValues(alpha: 0.7)),
          const SizedBox(height: 14),

          // Day title + Status pill
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      dayTitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.f(
                        17,
                        weight: FontWeight.w800,
                        color: gc.text,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      t.longDate(selectedDate),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.f(
                        12,
                        weight: FontWeight.w500,
                        color: gc.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _statusBadge(gc, isCompleted, isRest, dayOffReason, progress),
            ],
          ),

          if (routine != null && !isRest) ...[
            const SizedBox(height: 12),
            _progressSection(gc, progress),
            const SizedBox(height: 12),
            _exerciseList(context, gc, selectedDate, routine),
            if (routine.activities.isNotEmpty) ...[
              const SizedBox(height: 14),
              _activitiesSection(gc, selectedDate, routine.activities),
            ],
          ] else ...[
            const SizedBox(height: 14),
            _restCard(gc, dayOffReason, selectedWeekday == DateTime.sunday),
          ],

          const SizedBox(height: 14),
          _actionButtons(
            context,
            gc,
            selectedDate,
            routine,
            isCompleted,
            isRest,
            hasSession,
          ),
        ],
      ),
    );
  }

  Widget _dayChip(BuildContext context, GymColors gc, int i) {
    final date = fit.dateForWeekday(i);
    final selected = i == _selectedIndex;
    final done = fit.isDayCompletedOn(date);
    final isToday = i == fit.todayIndex;
    final off = fit.dayOffOn(date);
    final rest = !done && (off != null || fit.routinesOn(date).isEmpty);

    return Expanded(
      child: GestureDetector(
        key: ValueKey('day_chip_${fit.weekdayAt(i)}'),
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() => _selectedIndex = i);
        },
        onLongPress: () => showDayOffSheet(context, date),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Column(
            children: [
              Text(
                t.weekdayInitial(fit.weekdayAt(i)),
                style: AppTheme.f(
                  10,
                  weight: FontWeight.w700,
                  color: selected
                      ? gc.ember
                      : (isToday ? gc.text : gc.textTertiary),
                  letterSpacing: 0.4,
                ),
              ),
              const SizedBox(height: 7),
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: done
                      ? gc.ember
                      : (selected ? gc.emberSoft : gc.bgRaised2),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected
                        ? gc.ember
                        : (isToday && !done
                              ? gc.ember.withValues(alpha: 0.65)
                              : Colors.transparent),
                    width: selected ? 2 : 1.5,
                  ),
                ),
                child: done
                    ? Center(
                        child: SvgPathIcon(
                          Ic.checkBold,
                          size: 13,
                          color: gc.onEmber,
                        ),
                      )
                    : rest
                    ? Icon(
                        off != null ? dayOffIcon(off) : PhosphorIconsFill.bed,
                        size: 14,
                        color: selected ? gc.ember : gc.sage,
                      )
                    : Center(
                        child: Text(
                          '${date.day}',
                          style: AppTheme.f(
                            11.5,
                            weight: FontWeight.w700,
                            color: selected ? gc.ember : gc.textSecondary,
                          ),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statusBadge(
    GymColors gc,
    bool isCompleted,
    bool isRest,
    String? dayOffReason,
    ({int done, int total, int pct}) progress,
  ) {
    final Color bg;
    final Color fg;
    final IconData icon;
    final String label;

    if (isCompleted) {
      bg = gc.ember.withValues(alpha: 0.16);
      fg = gc.ember;
      icon = PhosphorIconsFill.checkCircle;
      label = 'Completed';
    } else if (isRest) {
      bg = gc.sageSoft;
      fg = gc.sage;
      icon = dayOffReason != null
          ? dayOffIcon(dayOffReason)
          : PhosphorIconsFill.bed;
      label = dayOffReason != null ? dayOffLabel(dayOffReason) : 'Rest Day';
    } else {
      bg = gc.bgRaised2;
      fg = gc.textSecondary;
      icon = PhosphorIconsRegular.circleDashed;
      label = '${progress.pct}%';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: fg),
          const SizedBox(width: 5),
          Text(
            label,
            style: AppTheme.f(11.5, weight: FontWeight.w700, color: fg),
          ),
        ],
      ),
    );
  }

  Widget _progressSection(
    GymColors gc,
    ({int done, int total, int pct}) progress,
  ) {
    final ratio = progress.total == 0
        ? 0.0
        : (progress.done / progress.total).clamp(0.0, 1.0);
    final barColor = progress.pct >= 100 ? gc.sage : gc.ember;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '${progress.done} of ${progress.total} exercises completed',
              style: AppTheme.f(
                12,
                weight: FontWeight.w600,
                color: gc.textSecondary,
              ),
            ),
            Text(
              '${progress.pct}%',
              style: AppTheme.f(12.5, weight: FontWeight.w800, color: barColor),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 6,
            backgroundColor: gc.bgRaised2,
            valueColor: AlwaysStoppedAnimation<Color>(barColor),
          ),
        ),
      ],
    );
  }

  Widget _exerciseList(
    BuildContext context,
    GymColors gc,
    DateTime day,
    Routine routine,
  ) {
    final slots = routine.exerciseIds;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (int i = 0; i < slots.length; i++) ...[
          if (routine.slotGroups[slots[i]] case final groupTitle?) ...[
            Padding(
              padding: EdgeInsets.only(top: i == 0 ? 0 : 8, bottom: 6, left: 2),
              child: Text(
                groupTitle.toUpperCase(),
                style: AppTheme.f(
                  10.5,
                  weight: FontWeight.w800,
                  color: gc.ember,
                  letterSpacing: 1.3,
                ),
              ),
            ),
          ],
          _exerciseRow(context, gc, day, routine, slots[i], i + 1),
          if (i < slots.length - 1) const SizedBox(height: 6),
        ],
      ],
    );
  }

  Widget _exerciseRow(
    BuildContext context,
    GymColors gc,
    DateTime day,
    Routine routine,
    String slot,
    int order,
  ) {
    final exId = slotExercise(slot);
    final Exercise? ex = fit.exerciseById(exId);
    final title = ex != null
        ? fit.routineExerciseName(routine, slot, ex)
        : (routine.labels[slot] ?? exId);
    final checked = fit.isDayItemChecked(day, 'ex:$slot');

    return Container(
      decoration: BoxDecoration(
        color: checked
            ? gc.emberSoft.withValues(alpha: 0.45)
            : gc.bgRaised2.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: checked
              ? gc.ember.withValues(alpha: 0.45)
              : gc.border.withValues(alpha: 0.45),
        ),
      ),
      child: Row(
        children: [
          Semantics(
            button: true,
            checked: checked,
            label: title,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                HapticFeedback.selectionClick();
                fit.toggleDayItemCheck(day, 'ex:$slot');
              },
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 11, 10, 11),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: checked ? gc.ember : Colors.transparent,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: checked ? gc.ember : gc.textTertiary,
                      width: 1.6,
                    ),
                  ),
                  child: checked
                      ? Icon(
                          PhosphorIconsBold.check,
                          size: 13,
                          color: gc.onEmber,
                        )
                      : null,
                ),
              ),
            ),
          ),
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                HapticFeedback.selectionClick();
                fit.toggleDayItemCheck(day, 'ex:$slot');
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 11),
                child: Row(
                  children: [
                    SizedBox(
                      width: 22,
                      child: Text(
                        '$order.',
                        style: AppTheme.f(
                          12,
                          weight: FontWeight.w700,
                          color: checked ? gc.ember : gc.textTertiary,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style:
                            AppTheme.f(
                              13.5,
                              weight: checked
                                  ? FontWeight.w600
                                  : FontWeight.w700,
                              color: checked ? gc.textSecondary : gc.text,
                            ).copyWith(
                              decoration: checked
                                  ? TextDecoration.lineThrough
                                  : null,
                              decorationColor: gc.textTertiary,
                            ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (ex != null)
            IconButton(
              icon: Icon(
                PhosphorIconsRegular.info,
                size: 17,
                color: gc.textTertiary,
              ),
              tooltip: 'Exercise details',
              visualDensity: VisualDensity.compact,
              onPressed: () => fit.openExercise(ex.id),
            )
          else
            const SizedBox(width: 10),
        ],
      ),
    );
  }

  Widget _activitiesSection(
    GymColors gc,
    DateTime day,
    List<RoutineActivity> activities,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 6),
          child: Text(
            'ADDITIONAL ACTIVITIES',
            style: AppTheme.f(
              10.5,
              weight: FontWeight.w700,
              color: gc.textTertiary,
              letterSpacing: 1.2,
            ),
          ),
        ),
        for (int i = 0; i < activities.length; i++) ...[
          _activityRow(gc, day, activities[i]),
          if (i < activities.length - 1) const SizedBox(height: 6),
        ],
      ],
    );
  }

  Widget _activityRow(GymColors gc, DateTime day, RoutineActivity act) {
    final checked = fit.isDayItemChecked(day, 'act:${act.id}');
    final IconData kindIcon = switch (act.kind) {
      'cardio' => PhosphorIconsRegular.heartbeat,
      'abs' => PhosphorIconsRegular.fire,
      _ => PhosphorIconsRegular.personArmsSpread,
    };

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        fit.toggleDayItemCheck(day, 'act:${act.id}');
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: checked
              ? gc.sageSoft.withValues(alpha: 0.7)
              : gc.bgRaised2.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: checked
                ? gc.sage.withValues(alpha: 0.45)
                : gc.border.withValues(alpha: 0.4),
          ),
        ),
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: checked ? gc.sage : Colors.transparent,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: checked ? gc.sage : gc.textTertiary,
                  width: 1.5,
                ),
              ),
              child: checked
                  ? const Icon(
                      PhosphorIconsBold.check,
                      size: 12,
                      color: Color(0xFF090909),
                    )
                  : null,
            ),
            const SizedBox(width: 10),
            Icon(
              kindIcon,
              size: 15,
              color: checked ? gc.sage : gc.textSecondary,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                act.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.f(
                  13,
                  weight: FontWeight.w600,
                  color: checked ? gc.text : gc.textSecondary,
                ),
              ),
            ),
            if (act.optional) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: gc.bgRaised,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: gc.border),
                ),
                child: Text(
                  'Optional',
                  style: AppTheme.f(
                    10,
                    weight: FontWeight.w600,
                    color: gc.textTertiary,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _restCard(GymColors gc, String? dayOffReason, bool isSunday) {
    final subtitle = dayOffReason != null
        ? 'Day marked as ${dayOffLabel(dayOffReason)}. Rest & recovery are preserved without requiring exercises.'
        : isSunday
        ? 'Designated weekly rest day — recover, hydrate, and prepare for Monday.'
        : 'No workout assigned today — rest and recover cleanly.';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: gc.sageSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: gc.sage.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: gc.sage.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(PhosphorIconsFill.bed, size: 18, color: gc.sage),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isSunday && dayOffReason == null
                      ? 'Sunday Rest Day'
                      : 'Rest & Recovery',
                  style: AppTheme.f(
                    14.5,
                    weight: FontWeight.w800,
                    color: gc.text,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: AppTheme.f(
                    12,
                    weight: FontWeight.w500,
                    color: gc.textSecondary,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionButtons(
    BuildContext context,
    GymColors gc,
    DateTime day,
    Routine? routine,
    bool isCompleted,
    bool isRest,
    bool hasSession,
  ) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _actionChip(
          gc: gc,
          icon: isCompleted
              ? PhosphorIconsFill.checkCircle
              : PhosphorIconsRegular.checkCircle,
          label: isCompleted ? 'Completed ✓' : 'Mark Completed',
          active: isCompleted,
          activeColor: gc.ember,
          onTap: () {
            HapticFeedback.selectionClick();
            if (isCompleted && hasSession) {
              fit.goHistory(month: day);
            } else {
              fit.setDayCompleted(day, !isCompleted);
            }
          },
        ),
        _actionChip(
          gc: gc,
          icon: isRest ? PhosphorIconsFill.bed : PhosphorIconsRegular.bed,
          label: fit.dayOffOn(day) == 'rest' ? 'Unmark Rest' : 'Mark Rest',
          active: fit.dayOffOn(day) == 'rest',
          activeColor: gc.sage,
          onTap: () {
            HapticFeedback.selectionClick();
            fit.toggleDayRest(day);
          },
        ),
        _actionChip(
          gc: gc,
          icon: PhosphorIconsRegular.person,
          label: 'Select Muscle',
          active: false,
          activeColor: gc.ember,
          onTap: () => fit.startWorkout(null, day),
        ),
        if (routine != null && routine.exerciseIds.isNotEmpty && !isRest)
          _actionChip(
            gc: gc,
            icon: PhosphorIconsFill.play,
            label: 'Start Session',
            active: true,
            activeColor: gc.ember,
            onTap: () => fit.startRoutine(routine, on: day),
          ),
      ],
    );
  }

  Widget _actionChip({
    required GymColors gc,
    required IconData icon,
    required String label,
    required bool active,
    required Color activeColor,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
        decoration: BoxDecoration(
          color: active ? activeColor : gc.bgRaised2,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: active ? activeColor : gc.border.withValues(alpha: 0.7),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: active ? const Color(0xFF090909) : gc.textSecondary,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: AppTheme.f(
                12,
                weight: FontWeight.w700,
                color: active ? const Color(0xFF090909) : gc.text,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
