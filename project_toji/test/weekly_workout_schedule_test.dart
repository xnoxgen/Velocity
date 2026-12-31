import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_toji/gym/app/gym_module.dart';
import 'package:project_toji/gym/catalog/weekly_split_seed.dart';
import 'package:project_toji/gym/l10n/l10n.dart';
import 'package:project_toji/gym/models/workout.dart';
import 'package:project_toji/gym/services/local_store.dart';
import 'package:project_toji/gym/state/fit_state.dart';
import 'package:project_toji/gym/theme/app_theme.dart' as gym_theme;
import 'package:project_toji/gym/widgets/weekly_schedule_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> initStore([Map<String, Object> initial = const {}]) async {
    SharedPreferences.setMockInitialValues(initial);
    await Store.instance.init();
    fit.loadFromStore();
  }

  group('Weekly Split Routine Data & Catalog Mapping', () {
    test('Seeds exact Mon-Sat workouts + Sunday Rest and preserves existing sessions', () async {
      final existingSession = LoggedSession(
        DateTime(2026, 12, 10, 18, 0),
        2400,
        [
          LoggedExercise('EIeI8Vf', 'Barbell Bench Press', 'chest', [
            LoggedSet(10, 60),
          ]),
        ],
        name: 'Previous Session',
      );
      await initStore({
        'gymmane_v1': jsonEncode({
          'onboarded': true,
          'sessions': [existingSession.toJson()],
        }),
      });

      expect(fit.scheduleVersion, kCurrentScheduleVersion);
      expect(fit.sessions.length, 1);
      expect(fit.sessions.first.name, 'Previous Session');

      // Monday - Legs (8 exercises, preserving duplicate Sumo Squats)
      final mon = fit.routineById(fit.weeklyPlan[DateTime.monday]!)!;
      expect(mon.focus, 'Legs');
      expect(mon.exerciseIds.length, 8);
      final monNames = [
        for (final slot in mon.exerciseIds)
          fit.routineExerciseName(
            mon,
            slot,
            fit.exerciseById(slotExercise(slot))!,
          ),
      ];
      expect(monNames, [
        'Squats DB',
        'Lunges',
        'Leg Press',
        'Leg Extension',
        'Sumo Squats',
        'Sumo Squats',
        'Leg Curl',
        'Calf Raise',
      ]);
      expect(mon.activities.map((a) => a.title).toList(), [
        'Cardio – 10 minutes',
        'Full Body Stretching',
      ]);

      // Tuesday - Chest (4 exercises)
      final tue = fit.routineById(fit.weeklyPlan[DateTime.tuesday]!)!;
      expect(tue.focus, 'Chest');
      expect(
        [
          for (final slot in tue.exerciseIds)
            fit.routineExerciseName(
              tue,
              slot,
              fit.exerciseById(slotExercise(slot))!,
            ),
        ],
        [
          'Incline Bench DB/BB',
          'Flat Bench DB/BB',
          'Decline Bench / Cable',
          'Incline Bench Close DB Press',
        ],
      );
      expect(tue.activities.map((a) => a.title).toList(), [
        'Abs – Any 3 to 4 exercises',
        'Cardio – 15 minutes',
        'Full Body Stretching',
      ]);
      expect(tue.activities.first.optional, true);

      // Wednesday - Shoulders (7 exercises)
      final wed = fit.routineById(fit.weeklyPlan[DateTime.wednesday]!)!;
      expect(wed.focus, 'Shoulders');
      expect(
        [
          for (final slot in wed.exerciseIds)
            fit.routineExerciseName(
              wed,
              slot,
              fit.exerciseById(slotExercise(slot))!,
            ),
        ],
        [
          'Overhead Press DB/BB',
          'Side Lateral DB/Cable',
          'Front Raise DB/Plates/Cable',
          'Upright Row BB/DB/Cable',
          'Face Pull Cable',
          'Reverse Fly',
          'Side Shrugs DB/BB',
        ],
      );

      // Thursday - Back (6 exercises)
      final thu = fit.routineById(fit.weeklyPlan[DateTime.thursday]!)!;
      expect(thu.focus, 'Back');
      expect(
        [
          for (final slot in thu.exerciseIds)
            fit.routineExerciseName(
              thu,
              slot,
              fit.exerciseById(slotExercise(slot))!,
            ),
        ],
        [
          'Bent Over Row Pronated Grip DB/BB',
          'Lat Pulldown Wide Grip',
          'Bent Over Supinated Grip DB/BB',
          'Seated Row Wide Grip',
          'Lat Pulldown Close Grip',
          'DB Shrugs',
        ],
      );

      // Friday - Biceps & Triceps (10 exercises, includes Table Triceps)
      final fri = fit.routineById(fit.weeklyPlan[DateTime.friday]!)!;
      expect(fri.focus, 'Biceps & Triceps');
      expect(
        [
          for (final slot in fri.exerciseIds)
            fit.routineExerciseName(
              fri,
              slot,
              fit.exerciseById(slotExercise(slot))!,
            ),
        ],
        [
          'DB Curl',
          'BB Curl',
          'Incline DB Curl',
          'Cable Curl',
          'Hammer Curl DB/Cable',
          'Pushdown Cable',
          'DB One Arm Extension',
          'Pushdown Cable V-Shape Grip',
          'Table Triceps',
          'DB Extension/Cable',
        ],
      );

      // Saturday - Cardio (2 timed exercises)
      final sat = fit.routineById(fit.weeklyPlan[DateTime.saturday]!)!;
      expect(sat.focus, 'Cardio');
      expect(
        [
          for (final slot in sat.exerciseIds)
            fit.routineExerciseName(
              sat,
              slot,
              fit.exerciseById(slotExercise(slot))!,
            ),
        ],
        ['Treadmill – 20 minutes', 'Cross Trainer – 15 minutes'],
      );

      // Sunday - Rest
      expect(fit.weeklyPlan.containsKey(DateTime.sunday), false);
    });

    test('Select Muscle catalog retrieves all routine exercises including Table Triceps', () async {
      await initStore({
        'gymmane_v1': jsonEncode({'onboarded': true}),
      });

      final tricepsList = fit.getFilteredExercises(['triceps']);
      expect(tricepsList.any((e) => e.id == 'table-triceps'), true);

      fit.toggleMuscle('quads');
      final quadList = fit.getFilteredExercises(fit.selectedMuscles);
      expect(quadList.any((e) => e.id == 'dumbbell-sumo-squat'), true);
      expect(quadList.any((e) => e.id == 'leg-extension'), true);
    });
  });

  group('Per-Date Checkmarks, Progress & Persistence', () {
    test('Independent duplicate checkboxes, separate day states, optional abs exclusion, and reload persistence', () async {
      await initStore({
        'gymmane_v1': jsonEncode({'onboarded': true}),
      });

      final monday = DateTime(2026, 12, 14); // Monday
      final tuesday = DateTime(2026, 12, 15); // Tuesday
      final monRoutine = fit.routineById(WeeklySplitIds.mondayLegs)!;
      final tueRoutine = fit.routineById(WeeklySplitIds.tuesdayChest)!;

      // Opening never auto-marks completed
      expect(fit.isDayCompletedOn(monday), false);
      expect(fit.routineDayProgress(monday, monRoutine).pct, 0);

      // Duplicate Sumo Squats are checked independently
      fit.toggleDayItemCheck(monday, 'ex:dumbbell-sumo-squat');
      expect(fit.isDayItemChecked(monday, 'ex:dumbbell-sumo-squat'), true);
      expect(fit.isDayItemChecked(monday, 'ex:dumbbell-sumo-squat#2'), false);

      // Check remaining 7 exercises on Monday -> 8 of 8 = 100%
      for (final slot in monRoutine.exerciseIds) {
        if (!fit.isDayItemChecked(monday, 'ex:$slot')) {
          fit.toggleDayItemCheck(monday, 'ex:$slot');
        }
      }
      final monProgress = fit.routineDayProgress(monday, monRoutine);
      expect(monProgress.done, 8);
      expect(monProgress.total, 8);
      expect(monProgress.pct, 100);

      // Monday completion does NOT affect Tuesday
      final tueProgressBefore = fit.routineDayProgress(tuesday, tueRoutine);
      expect(tueProgressBefore.done, 0);
      expect(tueProgressBefore.total, 4);

      // Optional Abs activity never inflates mandatory total
      expect(fit.routineDayProgress(tuesday, tueRoutine).total, 4);
      fit.toggleDayItemCheck(tuesday, 'act:tue_abs');
      expect(fit.isDayItemChecked(tuesday, 'act:tue_abs'), true);
      expect(fit.routineDayProgress(tuesday, tueRoutine).total, 4);

      // Manual Completed & Rest are distinct and survive reload
      fit.setDayCompleted(monday, true);
      fit.toggleDayRest(tuesday);
      fit.persistNow();
      await Future<void>.delayed(Duration.zero);

      fit.loadFromStore();
      expect(fit.isDayCompletedOn(monday), true);
      expect(fit.isDayItemChecked(monday, 'ex:dumbbell-sumo-squat#2'), true);
      expect(fit.dayOffOn(tuesday), 'rest');
      expect(fit.isDayCompletedOn(tuesday), false);

      // Unchecking persists too
      fit.toggleDayItemCheck(monday, 'ex:dumbbell-sumo-squat#2');
      expect(fit.routineDayProgress(monday, monRoutine).done, 7);
    });
  });

  group('WeeklyScheduleCard Widget Interaction', () {
    testWidgets(
      'Renders day-wise routines, updates checkboxes & progress bar, supports Rest and Completed',
      (WidgetTester tester) async {
        await initStore({
          'gymmane_v1': jsonEncode({'onboarded': true}),
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: gym_theme.AppTheme.dark,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [Locale('en')],
            home: AnimatedBuilder(
              animation: fit,
              builder: (_, _) => const Scaffold(
                body: SingleChildScrollView(child: WeeklyScheduleCard()),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Select Monday -> Legs (8 exercises, preserving duplicate Sumo Squats)
        expect(fit.weekdayAt(0), DateTime.monday);
        await tester.ensureVisible(
          find.byKey(const ValueKey('day_chip_${DateTime.monday}')),
        );
        await tester.tap(
          find.byKey(const ValueKey('day_chip_${DateTime.monday}')),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('Legs'), findsOneWidget);
        expect(find.text('Squats DB'), findsOneWidget);
        expect(find.text('Sumo Squats'), findsNWidgets(2));
        expect(find.text('Cardio – 10 minutes'), findsOneWidget);
        expect(find.text('Full Body Stretching'), findsOneWidget);
        expect(find.text('0 of 8 exercises completed'), findsOneWidget);

        // Tap first Sumo Squats -> 1 of 8 (13%)
        await tester.ensureVisible(find.text('Sumo Squats').first);
        await tester.tap(find.text('Sumo Squats').first);
        await tester.pumpAndSettle();
        expect(find.text('1 of 8 exercises completed'), findsOneWidget);

        // Switch to Tuesday -> Chest (4 exercises) + Abs optional
        await tester.ensureVisible(
          find.byKey(const ValueKey('day_chip_${DateTime.tuesday}')),
        );
        await tester.tap(
          find.byKey(const ValueKey('day_chip_${DateTime.tuesday}')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Incline Bench DB/BB'), findsOneWidget);
        expect(find.text('Abs – Any 3 to 4 exercises'), findsOneWidget);
        expect(find.text('Optional'), findsOneWidget);
        expect(find.text('0 of 4 exercises completed'), findsOneWidget);

        // Switch to Friday -> Biceps & Triceps subsections + Table Triceps
        await tester.ensureVisible(
          find.byKey(const ValueKey('day_chip_${DateTime.friday}')),
        );
        await tester.tap(
          find.byKey(const ValueKey('day_chip_${DateTime.friday}')),
        );
        await tester.pumpAndSettle();
        expect(find.text('BICEPS'), findsOneWidget);
        expect(find.text('TRICEPS'), findsOneWidget);
        expect(find.text('Table Triceps'), findsOneWidget);
        expect(find.text('0 of 10 exercises completed'), findsOneWidget);

        // Mark Friday completed manually
        await tester.ensureVisible(find.text('Mark Completed'));
        await tester.tap(find.text('Mark Completed'));
        await tester.pumpAndSettle();
        expect(find.text('Completed ✓'), findsOneWidget);

        // Toggle Rest on Friday (does not require exercises completed)
        await tester.ensureVisible(find.text('Mark Rest'));
        await tester.tap(find.text('Mark Rest'));
        await tester.pumpAndSettle();
        expect(find.text('Rest & Recovery'), findsOneWidget);
        await tester.ensureVisible(find.text('Unmark Rest'));
        await tester.tap(find.text('Unmark Rest'));
        await tester.pumpAndSettle();

        // Switch to Sunday -> Rest Day indicator
        await tester.ensureVisible(
          find.byKey(const ValueKey('day_chip_${DateTime.sunday}')),
        );
        await tester.tap(
          find.byKey(const ValueKey('day_chip_${DateTime.sunday}')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Sunday Rest Day'), findsOneWidget);

        // Sanity check GymModule itself is still present without error
        expect(GymModule.maxTextScale, 1.15);
      },
    );
  });
}
