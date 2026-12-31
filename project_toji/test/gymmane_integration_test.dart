import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_toji/data/services/gym_migration_service.dart';
import 'package:project_toji/data/services/label_storage_service.dart';
import 'package:project_toji/data/services/notes_storage_service.dart';
import 'package:project_toji/data/services/steps_storage_service.dart';
import 'package:project_toji/data/services/storage_service.dart';
import 'package:project_toji/gym/app/gym_module.dart';
import 'package:project_toji/gym/models/note.dart';
import 'package:project_toji/gym/models/nutrition.dart';
import 'package:project_toji/gym/models/workout.dart';
import 'package:project_toji/gym/services/community_apps.dart';
import 'package:project_toji/gym/services/local_store.dart';
import 'package:project_toji/gym/state/fit_state.dart'
    hide NotesState, StepsState;
import 'package:project_toji/gym/theme/app_colors.dart';
import 'package:project_toji/state/notes_state.dart';
import 'package:project_toji/state/physique_state.dart';
import 'package:project_toji/state/steps_state.dart';
import 'package:project_toji/ui/navigation/app_navigation_shell.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> initFreshStore([Map<String, Object> initial = const {}]) async {
    SharedPreferences.setMockInitialValues(initial);
    await Store.instance.init();
    fit.loadFromStore();
  }

  group('GymMane Black & Gold Theme and Compliance', () {
    test(
      'Uses Black & Gold palette tokens and disables AI/scanner features',
      () {
        expect(GymColors.dark.bg, const Color(0xFF090909));
        expect(GymColors.dark.bgRaised, const Color(0xFF191919));
        expect(GymColors.dark.bgRaised2, const Color(0xFF222222));
        expect(GymColors.dark.border, const Color(0xFF303030));
        expect(GymColors.dark.text, const Color(0xFFFFFFFF));
        expect(GymColors.dark.textSecondary, const Color(0xFFA8A8A8));
        expect(GymColors.dark.accent, const Color(0xFFD4AF37));
        expect(GymColors.dark.ember, const Color(0xFFD4AF37));
        expect(GymColors.dark.brass, const Color(0xFFF5D76E));
        expect(GymColors.dark.emberDeep, const Color(0xFF9C791D));
        expect(GymColors.dark.sage, const Color(0xFF65C98B));
        expect(GymColors.dark.danger, const Color(0xFFE57373));

        expect(GymColors.amoled.accent, const Color(0xFFD4AF37));
        expect(GymColors.light.ember, const Color(0xFF9C791D));

        expect(CommunityApps.scannerListed, false);
      },
    );
  });

  group('Legacy Migration & Local Persistence', () {
    test(
      'Migrates Project Toji user profile and onboarding to GymMane fit',
      () async {
        SharedPreferences.setMockInitialValues({
          'physique_app_settings': jsonEncode({
            'hasCompletedOnboarding': true,
            'themeMode': 'dark',
          }),
          'physique_user_profile': jsonEncode({
            'name': 'Kavya',
            'age': 21,
            'sex': 'Male',
            'heightCm': 185.0,
            'currentWeightKg': 82.5,
            'fitnessGoal': 'hypertrophy',
          }),
        });
        final storage = await StorageService.init();
        await Store.instance.init();
        fit.loadFromStore();

        expect(fit.onboarded, false);
        GymMigrationService.migrateIfNeeded(storage);
        await Future<void>.delayed(Duration.zero);

        expect(fit.onboarded, true);
        expect(fit.aiOn, false);

        // Re-load from Store to verify persisted migration
        fit.loadFromStore();
        expect(fit.onboarded, true);
        expect(fit.profile.name, 'Kavya');
      },
    );

    test(
      'Exercise library filters and custom exercise persist across reload',
      () async {
        await initFreshStore({
          'gymmane_v1': jsonEncode({'onboarded': true}),
        });

        expect(fit.allExercises.length, greaterThan(50));

        final customId = fit.addCustomExercise(
          name: 'Gold Seal Press',
          primary: 'chest',
          equipment: 'Barbell',
          difficulty: 'Intermediate',
          steps: ['Set arch', 'Press smoothly'],
        );
        fit.persistNow();
        await Future<void>.delayed(Duration.zero);

        fit.loadFromStore();
        final loaded = fit.customExercises
            .where((e) => e.id == customId)
            .toList();
        expect(loaded.length, 1);
        expect(loaded.first.name, 'Gold Seal Press');

        fit.updateCustomExercise(
          customId,
          name: 'Gold Incline Press',
          primary: 'chest',
          equipment: 'Dumbbell',
          difficulty: 'Advanced',
          steps: ['Control eccentric'],
          mode: '',
        );
        fit.persistNow();
        await Future<void>.delayed(Duration.zero);

        fit.loadFromStore();
        expect(
          fit.customExercises.firstWhere((e) => e.id == customId).name,
          'Gold Incline Press',
        );

        fit.deleteCustomExercise(customId);
        fit.persistNow();
        await Future<void>.delayed(Duration.zero);

        fit.loadFromStore();
        expect(fit.customExercises.where((e) => e.id == customId), isEmpty);
      },
    );

    test(
      'Workout tracking, set types, finish session, CSV & JSON persistence',
      () async {
        await initFreshStore({
          'gymmane_v1': jsonEncode({'onboarded': true}),
        });

        final firstId = fit.allExercises.first.id;
        fit.startWithExercise(firstId);
        expect(fit.session, isNotNull);

        fit.setSessionWeight(0, 0, 80.0);
        fit.setSessionReps(0, 0, 8);
        fit.setSessionRpe(0, 0, 8.5);
        fit.setSetKind(0, 0, SetKind.normal);
        fit.toggleSet(0, 0);

        fit.addSet(0);
        fit.setSetKind(0, 1, SetKind.drop);
        fit.setSessionWeight(0, 1, 60.0);
        fit.setSessionReps(0, 1, 12);
        fit.toggleSet(0, 1);

        final beforeCount = fit.sessions.length;
        fit.finishSession();
        fit.saveAndExit();
        fit.persistNow();
        await Future<void>.delayed(Duration.zero);

        fit.loadFromStore();
        expect(fit.sessions.length, beforeCount + 1);
        final last = fit.sessions.last;
        expect(last.exercises.first.sets.length, greaterThanOrEqualTo(2));

        final csv = Store.instance.exportCsv(fit.sessions);
        expect(csv, contains('date,exercise,muscle,set'));
        final exported = Store.instance.exportJson(Store.instance.load());
        expect(exported, contains('sessions'));
      },
    );

    test('Routines, measurements, training journal, and nutrition persist across reload', () async {
      await initFreshStore({
        'gymmane_v1': jsonEncode({'onboarded': true}),
      });

      final routineId = fit.createRoutine('Golden Split');
      fit.toggleRoutineExercise(routineId, fit.allExercises.first.id);
      fit.renameRoutine(routineId, 'Golden Upper');
      fit.addMeasure('waist', 81.5, note: 'Morning check-in');

      fit.saveNote(
        exerciseId: fit.allExercises.first.id,
        date: DateTime(2026, 12, 10),
        kind: NoteKind.note,
        text: 'Kept elbows tucked cleanly',
        pinned: true,
      );

      fit.logQuick(
        'Chicken Bowl',
        const Macros(kcal: 620, protein: 52, carbs: 58, fat: 16),
      );
      fit.addWater(500);

      fit.persistNow();
      await Future<void>.delayed(Duration.zero);

      fit.loadFromStore();
      expect(
        fit.routines.any((r) => r.id == routineId && r.name == 'Golden Upper'),
        true,
      );
      expect(
        fit.measures.any(
          (m) => m.key == 'waist' && (m.value - 81.5).abs() < 0.01,
        ),
        true,
      );
      expect(
        fit.notes.any(
          (n) => n.text == 'Kept elbows tucked cleanly' && n.pinned,
        ),
        true,
      );
      expect(
        fit.foodLog.any((f) => f.name == 'Chicken Bowl' && f.per.kcal == 620),
        true,
      );
      expect(fit.waterLog.any((w) => w.ml == 500), true);
    });
  });

  group('GymModule UI & Multi-Tab Integration', () {
    testWidgets(
      'Navigates internal GymMane tabs cleanly alongside Notes and Steps',
      (WidgetTester tester) async {
        final oldOnError = FlutterError.onError;
        FlutterError.onError = (FlutterErrorDetails details) {
          if (details.toString().contains('ListTile background color')) {
            return;
          }
          oldOnError?.call(details);
        };
        addTearDown(() => FlutterError.onError = oldOnError);

        await initFreshStore({
          'physique_app_settings': jsonEncode({'hasCompletedOnboarding': true}),
          'gymmane_v1': jsonEncode({'onboarded': true}),
        });
        final storage = await StorageService.init();
        final notesStorage = await NotesStorageService.init();
        final labelStorage = await LabelStorageService.init();
        final stepsStorage = await StepsStorageService.init();

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
              FlutterQuillLocalizations.delegate,
            ],
            supportedLocales: const [
              Locale('en', ''),
              ...FlutterQuillLocalizations.supportedLocales,
            ],
            home: AppNavigationShell(
              notesState: NotesState(notesStorage, labelStorage),
              physiqueState: PhysiqueState(storage),
              stepsState: StepsState(stepsStorage),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(GymModule), findsOneWidget);

        await tester.tap(find.bySemanticsLabel('EXERCISES'));
        await tester.pump(const Duration(milliseconds: 450));
        expect(fit.route, 'exercises');

        await tester.tap(find.bySemanticsLabel('PROGRESS'));
        await tester.pump(const Duration(milliseconds: 450));
        expect(fit.route, 'progress');

        await tester.tap(find.bySemanticsLabel('PROFILE'));
        await tester.pump(const Duration(milliseconds: 450));
        expect(fit.route, 'settings');

        await tester.tap(find.bySemanticsLabel('HOME'));
        await tester.pump(const Duration(milliseconds: 450));
        expect(fit.route, 'home');
      },
    );
  });
}
