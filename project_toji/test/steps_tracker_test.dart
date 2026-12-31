import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_toji/core/theme/app_theme.dart';
import 'package:project_toji/data/models/step_record.dart';
import 'package:project_toji/data/services/step_platform_service.dart';
import 'package:project_toji/data/services/steps_storage_service.dart';
import 'package:project_toji/state/steps_state.dart';
import 'package:project_toji/ui/steps/steps_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeStepPlatformService extends StepPlatformService {
  StepPermissionStatus status = const StepPermissionStatus();
  bool requestAllCalled = false;
  bool requestStepsCalled = false;
  bool requestHealthCalled = false;

  _FakeStepPlatformService();

  @override
  Future<StepPermissionStatus> getPermissionStatus() async => status;

  @override
  Future<StepPermissionStatus> requestStepsPermission() async {
    requestStepsCalled = true;
    status = StepPermissionStatus(
      stepsGranted: true,
      healthGranted: status.healthGranted,
      bodySensorsGranted: status.bodySensorsGranted,
      healthConnectGranted: status.healthConnectGranted,
      healthConnectAvailable: status.healthConnectAvailable,
      hasStepSensor: true,
    );
    return status;
  }

  @override
  Future<StepPermissionStatus> requestHealthPermission() async {
    requestHealthCalled = true;
    status = StepPermissionStatus(
      stepsGranted: status.stepsGranted,
      healthGranted: true,
      bodySensorsGranted: true,
      healthConnectGranted: true,
      healthConnectAvailable: true,
      hasStepSensor: status.hasStepSensor,
    );
    return status;
  }

  @override
  Future<StepPermissionStatus> requestAllPermissions() async {
    requestAllCalled = true;
    status = const StepPermissionStatus(
      stepsGranted: true,
      healthGranted: true,
      bodySensorsGranted: true,
      healthConnectGranted: true,
      healthConnectAvailable: true,
      hasStepSensor: true,
    );
    return status;
  }

  @override
  Future<bool> startStepSensor() async => status.stepsGranted;

  @override
  Future<Map<String, int>> readHealthStepsHistory({int days = 14}) async => {};
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('StepsStorageService & StepsState Tests', () {
    test(
      'Persists daily steps, goal, and calculates streak accurately',
      () async {
        final storage = await StepsStorageService.init();
        final fixedNow = DateTime(2026, 12, 1, 18, 0);
        final state = StepsState(storage, nowProvider: () => fixedNow);

        expect(state.dailyGoal, 10000);
        expect(state.todaySteps, 0);

        await state.updateDailyGoal(8000);
        await state.setStepsForDate(fixedNow, 8500);
        await state.setStepsForDate(
          fixedNow.subtract(const Duration(days: 1)),
          9200,
        );
        await state.setStepsForDate(
          fixedNow.subtract(const Duration(days: 2)),
          8100,
        );

        expect(state.todaySteps, 8500);
        expect(state.dailyGoal, 8000);
        expect(state.goalMetStreak, 3);

        // Reload from SharedPreferences
        final reloadedStorage = await StepsStorageService.init();
        final reloadedState = StepsState(
          reloadedStorage,
          nowProvider: () => fixedNow,
        );
        expect(reloadedState.todaySteps, 8500);
        expect(reloadedState.dailyGoal, 8000);
        expect(reloadedState.goalMetStreak, 3);
      },
    );

    test(
      'Aggregates Daily, Weekly, Monthly, and Yearly chart series accurately',
      () async {
        final storage = await StepsStorageService.init();
        final fixedNow = DateTime(2026, 12, 1, 18, 0); // Tuesday
        final state = StepsState(storage, nowProvider: () => fixedNow);

        await state.setStepsForDate(DateTime(2026, 12, 1), 6000);
        await state.setStepsForDate(
          DateTime(2026, 11, 30),
          4000,
        ); // Mon same week
        await state.setStepsForDate(
          DateTime(2026, 11, 25),
          7500,
        ); // Previous week
        await state.setStepsForDate(DateTime(2025, 6, 15), 11000); // Last year

        final daily = state.getChartPoints(StepsPeriod.daily);
        expect(daily.length, 14);
        expect(daily.last.steps, 6000);
        expect(daily[daily.length - 2].steps, 4000);

        final weekly = state.getChartPoints(StepsPeriod.weekly);
        expect(weekly.length, 8);
        expect(weekly.last.steps, 10000); // 6000 + 4000 in current week
        expect(weekly[weekly.length - 2].steps, 7500);

        final monthly = state.getChartPoints(StepsPeriod.monthly);
        expect(monthly.length, 12);
        expect(monthly.last.steps, 6000); // Dec 2026
        expect(
          monthly[monthly.length - 2].steps,
          11500,
        ); // Nov 2026: 4000 + 7500

        final yearly = state.getChartPoints(StepsPeriod.yearly);
        expect(yearly.length, 5);
        expect(yearly.last.axisLabel, '2026');
        expect(yearly.last.steps, 17500);
        expect(yearly[yearly.length - 2].axisLabel, '2025');
        expect(yearly[yearly.length - 2].steps, 11000);
      },
    );

    test('Permission requests grant Steps and Health permissions via platform bridge', () async {
      final storage = await StepsStorageService.init();
      final fakePlatform = _FakeStepPlatformService();
      final state = StepsState(storage, platformService: fakePlatform);

      await state.initializePlatform();
      expect(state.permissionStatus.stepsGranted, isFalse);
      expect(state.permissionStatus.healthGranted, isFalse);

      await state.requestAllPermissions();
      expect(fakePlatform.requestAllCalled, isTrue);
      expect(state.permissionStatus.stepsGranted, isTrue);
      expect(state.permissionStatus.healthGranted, isTrue);
      expect(state.isSensorActive, isTrue);
    });
  });

  group('StepsScreen Widget Tests', () {
    testWidgets(
      'Prompts for Steps and Health permissions and switches Daily/Weekly/Monthly/Yearly graphs',
      (WidgetTester tester) async {
        final storage = await StepsStorageService.init();
        final fakePlatform = _FakeStepPlatformService();
        final state = StepsState(storage, platformService: fakePlatform);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.darkTheme,
            home: StepsScreen(stepsState: state, isActive: true),
          ),
        );
        await tester.pumpAndSettle();

        // Permission prompt dialog appears on first entry when missing
        expect(find.text('Steps & Health Permissions'), findsOneWidget);
        expect(find.text('Allow Access'), findsOneWidget);

        await tester.tap(find.text('Allow Access'));
        await tester.pumpAndSettle();

        expect(fakePlatform.requestAllCalled, isTrue);
        expect(find.text('SENSOR LIVE'), findsOneWidget);

        // Quick add steps updates daily total
        await tester.tap(find.text('+500'));
        await tester.pumpAndSettle();
        expect(find.text('500'), findsWidgets);

        // Switch through Daily, Weekly, Monthly, Yearly graph periods
        expect(find.text('DAILY STEP GRAPH'), findsOneWidget);

        await tester.tap(find.text('WEEKLY'));
        await tester.pumpAndSettle();
        expect(find.text('WEEKLY STEP GRAPH'), findsOneWidget);

        await tester.tap(find.text('MONTHLY'));
        await tester.pumpAndSettle();
        expect(find.text('MONTHLY STEP GRAPH'), findsOneWidget);

        await tester.tap(find.text('YEARLY'));
        await tester.pumpAndSettle();
        expect(find.text('YEARLY STEP GRAPH'), findsOneWidget);
      },
    );
  });
}
