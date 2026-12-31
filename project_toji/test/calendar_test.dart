import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_toji/core/theme/app_theme.dart';
import 'package:project_toji/data/models/calendar_event_model.dart';
import 'package:project_toji/data/services/calendar_storage_service.dart';
import 'package:project_toji/state/calendar_state.dart';
import 'package:project_toji/ui/calendar/calendar_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('CalendarEventModel Tests', () {
    test('Serializes and calculates stable isolated notification IDs & yearly occurrences', () {
      final created = DateTime(2026, 12, 15, 9, 0);
      final ev = CalendarEventModel(
        id: 'ev_birthday_1',
        title: 'Mom Birthday',
        description: 'Order flowers',
        dateTime: DateTime(2026, 5, 20, 9, 0),
        isAllDay: true,
        category: CalendarEventCategory.birthday,
        isAlarmEnabled: true,
        isNotificationEnabled: true,
        advanceMinutes: 1440,
        repeatYearly: true,
        createdAt: created,
        updatedAt: created,
      );

      final roundtrip = CalendarEventModel.fromJson(ev.toJson());
      expect(roundtrip.id, 'ev_birthday_1');
      expect(roundtrip.title, 'Mom Birthday');
      expect(roundtrip.category, CalendarEventCategory.birthday);
      expect(roundtrip.isAlarmEnabled, true);
      expect(roundtrip.advanceMinutes, 1440);
      expect(roundtrip.repeatYearly, true);

      // Isolated 200M..999M ID range
      expect(roundtrip.stableNotificationId, greaterThanOrEqualTo(200000000));
      expect(
        roundtrip.stableNotificationId,
        CalendarEventModel.notificationIdFor('ev_birthday_1'),
      );

      // Next occurrence rolls forward after May 20 2026
      final next = roundtrip.nextOccurrence(DateTime(2026, 12, 15, 10, 0));
      expect(next.year, 2027);
      expect(next.month, 5);
      expect(next.day, 20);
      expect(roundtrip.occursOnDate(DateTime(2028, 5, 20)), true);
    });
  });

  group('CalendarStorageService & CalendarState Persistence', () {
    test(
      'Persists add, update, category filter, and delete across reloads',
      () async {
        final storage = await CalendarStorageService.init();
        final state = CalendarState(storage);

        final targetDay = DateTime(2026, 12, 20, 14, 30);
        final event = CalendarEventModel(
          id: 'cal_exam_1',
          title: 'Final Exam',
          description: 'Room 204',
          dateTime: targetDay,
          category: CalendarEventCategory.important,
          isAlarmEnabled: true,
          isNotificationEnabled: true,
          advanceMinutes: 15,
          createdAt: targetDay,
          updatedAt: targetDay,
        );

        await state.addEvent(event);
        expect(state.eventsForDay(targetDay).length, 1);
        expect(state.hasAlarmOrImportantOn(targetDay), true);

        // Reload from SharedPreferences
        final reloadedStorage = await CalendarStorageService.init();
        final reloaded = CalendarState(reloadedStorage);
        expect(reloaded.events.length, 1);
        expect(reloaded.events.first.title, 'Final Exam');
        expect(reloaded.events.first.isAlarmEnabled, true);
        expect(reloaded.events.first.advanceMinutes, 15);

        await reloaded.updateEvent(
          reloaded.events.first.copyWith(
            title: 'Updated Exam',
            advanceMinutes: 30,
          ),
        );
        final afterUpdate = CalendarState(await CalendarStorageService.init());
        expect(afterUpdate.events.first.title, 'Updated Exam');
        expect(afterUpdate.events.first.advanceMinutes, 30);

        await afterUpdate.deleteEvent('cal_exam_1');
        final afterDelete = CalendarState(await CalendarStorageService.init());
        expect(afterDelete.events, isEmpty);
      },
    );
  });

  group('CalendarScreen Widget Tests', () {
    testWidgets('Creates an important date with alarm via editor sheet', (
      WidgetTester tester,
    ) async {
      final storage = await CalendarStorageService.init();
      final state = CalendarState(storage);
      final fixedDay = DateTime(2026, 12, 15);
      state.selectDate(fixedDay);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: CalendarScreen(calendarState: state),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Calendar'), findsOneWidget);
      expect(find.text('Add Event'), findsOneWidget);

      await tester.tap(find.text('Add Event'));
      await tester.pumpAndSettle();

      expect(find.text('Add Important Date / Event'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, 'Project Review');
      await tester.ensureVisible(find.text('10m before'));
      await tester.tap(find.text('10m before'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Save Event'));
      await tester.tap(find.text('Save Event'));
      await tester.pumpAndSettle();

      expect(state.events.length, 1);
      expect(state.events.first.title, 'Project Review');
      expect(state.events.first.isAlarmEnabled, true);
      expect(state.events.first.advanceMinutes, 10);
      expect(find.text('Project Review'), findsWidgets);
    });
  });
}
