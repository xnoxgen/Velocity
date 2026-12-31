import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_toji/core/widgets/section_animated_background.dart';
import 'package:project_toji/data/services/gym_migration_service.dart';
import 'package:project_toji/data/services/label_storage_service.dart';
import 'package:project_toji/data/services/notes_storage_service.dart';
import 'package:project_toji/data/services/steps_storage_service.dart';
import 'package:project_toji/data/services/storage_service.dart';
import 'package:project_toji/gym/app/gym_module.dart';
import 'package:project_toji/gym/services/local_store.dart';
import 'package:project_toji/gym/state/fit_state.dart'
    hide NotesState, StepsState;
import 'package:project_toji/gym/widgets/app_background.dart';
import 'package:project_toji/gym/widgets/snow.dart';
import 'package:project_toji/state/notes_state.dart';
import 'package:project_toji/state/physique_state.dart';
import 'package:project_toji/state/steps_state.dart';
import 'package:project_toji/ui/navigation/app_navigation_shell.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'AppNavigationShell defaults to Gym and switches to Notes cleanly',
    (WidgetTester tester) async {
      final oldOnError = FlutterError.onError;
      FlutterError.onError = (FlutterErrorDetails details) {
        if (details.toString().contains('ListTile background color')) {
          return;
        }
        oldOnError?.call(details);
      };
      addTearDown(() => FlutterError.onError = oldOnError);

      SharedPreferences.setMockInitialValues({
        'physique_app_settings': '{"hasCompletedOnboarding": true}',
      });
      final storage = await StorageService.init();
      final notesStorage = await NotesStorageService.init();
      final labelStorage = await LabelStorageService.init();
      final stepsStorage = await StepsStorageService.init();
      await Store.instance.init();
      fit.loadFromStore();
      GymMigrationService.migrateIfNeeded(storage);

      final physiqueState = PhysiqueState(storage);
      final notesState = NotesState(notesStorage, labelStorage);
      final stepsState = StepsState(stepsStorage);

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
            notesState: notesState,
            physiqueState: physiqueState,
            stepsState: stepsState,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Default top-level destination is Gym (index 2)
      expect(find.text('Gym'), findsWidgets);
      expect(find.text('Notes'), findsWidgets);
      expect(find.text('Calendar'), findsWidgets);
      expect(find.text('Steps'), findsWidgets);

      // GymMane bottom navigation destinations render inside GymModule
      expect(find.byType(GymModule), findsOneWidget);
      expect(find.bySemanticsLabel('HOME'), findsOneWidget);
      expect(find.bySemanticsLabel('PROGRESS'), findsOneWidget);
      expect(find.bySemanticsLabel('EXERCISES'), findsOneWidget);
      expect(find.bySemanticsLabel('PROFILE'), findsOneWidget);

      // Switch top-level to Notes
      await tester.tap(find.text('Notes').first);
      await tester.pumpAndSettle();

      // Verify Notes module is displayed with shared animated background
      expect(find.text('NOTES & REMINDERS'), findsOneWidget);
      expect(find.text('Personal Notes'), findsOneWidget);
      expect(find.text('All Notes'), findsOneWidget);
      expect(find.byType(SectionAnimatedBackground), findsOneWidget);
      expect(
        find.byType(SectionAnimatedBackground, skipOffstage: false),
        findsNWidgets(3),
      );
      expect(
        tester
            .widget<SectionAnimatedBackground>(
              find.byType(SectionAnimatedBackground),
            )
            .isActive,
        isTrue,
      );
      expect(
        tester
            .widgetList<SnowLayer>(find.byType(SnowLayer, skipOffstage: false))
            .where((s) => !s.front && s.enabled)
            .length,
        1,
      );
      expect(find.byType(AppBackground), findsOneWidget);

      // Switch top-level to Calendar
      await tester.tap(find.text('Calendar').first);
      await tester.pumpAndSettle();
      expect(find.text('IMPORTANT DATES & ALARMS'), findsOneWidget);
      expect(find.text('Add Event'), findsOneWidget);
      expect(find.byType(SectionAnimatedBackground), findsOneWidget);
      expect(
        tester
            .widget<SectionAnimatedBackground>(
              find.byType(SectionAnimatedBackground),
            )
            .isActive,
        isTrue,
      );
      expect(find.byType(AppBackground), findsOneWidget);
      expect(
        tester
            .widgetList<SnowLayer>(find.byType(SnowLayer, skipOffstage: false))
            .where((s) => !s.front && s.enabled)
            .length,
        1,
      );

      // Switch top-level to Steps (4th button)
      await tester.tap(find.text('Steps').first);
      await tester.pumpAndSettle();

      // Dismiss permission prompt if shown on first entry
      if (find.text('Not Now').evaluate().isNotEmpty) {
        await tester.tap(find.text('Not Now'));
        await tester.pumpAndSettle();
      }

      expect(find.text('STEP TRACKER'), findsOneWidget);
      expect(find.text('Daily Steps'), findsOneWidget);
      expect(find.byType(SectionAnimatedBackground), findsOneWidget);
      expect(
        tester
            .widget<SectionAnimatedBackground>(
              find.byType(SectionAnimatedBackground),
            )
            .isActive,
        isTrue,
      );
      expect(find.byType(AppBackground), findsOneWidget);
      expect(
        tester
            .widgetList<SnowLayer>(find.byType(SnowLayer, skipOffstage: false))
            .where((s) => !s.front && s.enabled)
            .length,
        1,
      );

      // Switch back to Gym
      await tester.tap(find.text('Gym').first);
      await tester.pumpAndSettle();

      // Verify GymMane module is displayed again
      expect(find.byType(GymModule), findsOneWidget);
      expect(find.bySemanticsLabel('HOME'), findsOneWidget);
      expect(find.bySemanticsLabel('PROGRESS'), findsOneWidget);
      expect(find.bySemanticsLabel('EXERCISES'), findsOneWidget);
      expect(
        tester
            .widgetList<SectionAnimatedBackground>(
              find.byType(SectionAnimatedBackground, skipOffstage: false),
            )
            .where((b) => b.isActive)
            .length,
        0,
      );
      expect(
        tester
            .widgetList<SnowLayer>(find.byType(SnowLayer, skipOffstage: false))
            .where((s) => s.front && s.enabled)
            .length,
        1,
      );
      expect(find.bySemanticsLabel('PROFILE'), findsOneWidget);
    },
  );
}
