import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'core/theme/app_theme.dart';
import 'core/theme/app_typography.dart';
import 'data/services/calendar_storage_service.dart';
import 'data/services/gym_migration_service.dart';
import 'data/services/label_storage_service.dart';
import 'data/services/notes_storage_service.dart';
import 'data/services/reminder_notification_service.dart';
import 'data/services/steps_storage_service.dart';
import 'data/services/storage_service.dart';
import 'data/services/widget_update_service.dart';
import 'gym/l10n/app_localizations.dart';
import 'gym/services/alarm_store.dart';
import 'gym/services/auto_backup.dart';
import 'gym/services/graphics_mode.dart';
import 'gym/services/heart_rate.dart';
import 'gym/services/librepods_hrm.dart';
import 'gym/services/live_recovery.dart';
import 'gym/services/live_workout.dart';
import 'gym/services/local_store.dart';
import 'gym/services/media_store.dart';
import 'gym/services/nfc_tags.dart';
import 'gym/services/rest_alarm.dart';
import 'gym/services/screen_awake.dart';
import 'gym/state/fit_state.dart' hide NotesState, StepsState;
import 'src/rust/frb_generated.dart';
import 'state/calendar_state.dart';
import 'state/notes_state.dart';
import 'state/physique_state.dart';
import 'state/steps_state.dart';
import 'ui/navigation/app_navigation_shell.dart';
import 'ui/onboarding/onboarding_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // Set system UI overlay style
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Color(0xFF121212),
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  runApp(const AppBootstrap());
}

class AppBootstrap extends StatefulWidget {
  const AppBootstrap({super.key});

  @override
  State<AppBootstrap> createState() => _AppBootstrapState();
}

class _AppBootstrapState extends State<AppBootstrap> {
  late Future<_AppServices> _initialization;

  bool get _isTestEnv =>
      WidgetsBinding.instance.runtimeType.toString().contains('Test');

  @override
  void initState() {
    super.initState();
    _initialization = _initialize();
  }

  Future<_AppServices> _initialize() async {
    final storage = await StorageService.init();
    final notesStorage = await NotesStorageService.init();
    final labelStorage = await LabelStorageService.init();
    final stepsStorage = await StepsStorageService.init();
    final calendarStorage = await CalendarStorageService.init();

    await Future.wait([
      initializeDateFormatting(),
      Store.instance.init(),
      if (!_isTestEnv) MediaStore.init(),
      if (!_isTestEnv) AlarmStore.init(),
    ]);

    if (!_isTestEnv) {
      GraphicsMode.load();
    }

    fit.loadFromStore();
    NfcTags.load();
    GymMigrationService.migrateIfNeeded(storage);

    final physiqueState = PhysiqueState(storage);
    final notesState = NotesState(notesStorage, labelStorage);
    final stepsState = StepsState(stepsStorage);
    final calendarState = CalendarState(calendarStorage);

    return _AppServices(
      storage: storage,
      physiqueState: physiqueState,
      notesState: notesState,
      stepsState: stepsState,
      calendarState: calendarState,
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_AppServices>(
      future: _initialization,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              brightness: Brightness.dark,
              fontFamily: AppTypography.fontFamily,
            ),
            home: Scaffold(
              backgroundColor: const Color(0xFF121212),
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.error_outline,
                        color: Color(0xFFE57373),
                        size: 48,
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Unable to initialize Velocity',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        kReleaseMode
                            ? 'An unexpected error occurred during startup.'
                            : '${snapshot.error}',
                        style: const TextStyle(color: Colors.white70),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 20),
                      ElevatedButton(
                        onPressed: () {
                          setState(() {
                            _initialization = _initialize();
                          });
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFD4AF37),
                          foregroundColor: const Color(0xFF090909),
                        ),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }

        if (!snapshot.hasData) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              brightness: Brightness.dark,
              fontFamily: AppTypography.fontFamily,
            ),
            home: const Scaffold(
              backgroundColor: Color(0xFF090909),
              body: Center(
                child: CircularProgressIndicator(color: Color(0xFFD4AF37)),
              ),
            ),
          );
        }

        final services = snapshot.data!;

        return PhysiqueApp(
          storage: services.storage,
          state: services.physiqueState,
          notesState: services.notesState,
          stepsState: services.stepsState,
          calendarState: services.calendarState,
        );
      },
    );
  }
}

class _AppServices {
  final StorageService storage;
  final PhysiqueState physiqueState;
  final NotesState notesState;
  final StepsState stepsState;
  final CalendarState calendarState;

  const _AppServices({
    required this.storage,
    required this.physiqueState,
    required this.notesState,
    required this.stepsState,
    required this.calendarState,
  });
}

class PhysiqueApp extends StatefulWidget {
  final StorageService storage;
  final PhysiqueState state;
  final NotesState notesState;
  final StepsState stepsState;
  final CalendarState? calendarState;

  const PhysiqueApp({
    super.key,
    required this.storage,
    required this.state,
    required this.notesState,
    required this.stepsState,
    this.calendarState,
  });

  @override
  State<PhysiqueApp> createState() => _PhysiqueAppState();
}

class _PhysiqueAppState extends State<PhysiqueApp> {
  bool _postFrameServicesInitialized = false;
  VoidCallback? _physiqueListener;
  VoidCallback? _notesListener;
  VoidCallback? _fitListener;

  bool get _isTestEnv =>
      WidgetsBinding.instance.runtimeType.toString().contains('Test');

  void _syncGymSideEffects() {
    if (_isTestEnv) return;
    try {
      LiveWorkout.sync();
      LiveRecovery.sync();
      unawaited(LibrePodsHrm.sync(fit.librePodsHrm && fit.isWorkoutRunning));
      ScreenAwake.keepOn(fit.screenStaysOn);
      final heart = HeartRate.strap;
      final s = fit.session;
      heart.sync(
        owner: s,
        live: s != null && !s.complete && s.manual == false,
        allowed: fit.strapId.isNotEmpty,
        args: fit.strapId,
      );
      final stats = heart.stats;
      if (stats != null && s != null && s.complete) fit.fileHeart(stats);
    } catch (e) {
      debugPrint('Gym side effects error: $e');
    }
  }

  void _syncHomeWidgets() {
    WidgetUpdateService.scheduleSync(
      physiqueState: widget.state,
      notesState: widget.notesState,
    );
  }

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted || _postFrameServicesInitialized) return;
      _postFrameServicesInitialized = true;

      try {
        final notificationService = ReminderNotificationService();
        await notificationService.init();
        if (widget.calendarState != null) {
          unawaited(widget.calendarState!.rescheduleAll());
        }
      } catch (e) {
        debugPrint('NotificationService init error: $e');
      }

      if (!_isTestEnv && !kIsWeb) {
        try {
          await RustLib.init();
        } catch (e) {
          debugPrint('RustLib init error: $e');
        }
      }

      if (!_isTestEnv) {
        try {
          await RestAlarm.instance.init();
          fit.syncPhotoReminder();
          fit.syncMeasureReminder();
          fit.syncTrainReminder();
          fit.syncRecoveryNotice();
          AutoBackup.instance.init();
          unawaited(HeartStrap.init());
          LibrePodsHrm.init();
          GraphicsMode.watchFirstFrame();
        } catch (e) {
          debugPrint('Gym services init error: $e');
        }
      }

      try {
        await WidgetUpdateService.syncWidgetData(
          physiqueState: widget.state,
          notesState: widget.notesState,
        );
      } catch (e) {
        debugPrint('WidgetUpdateService initial sync error: $e');
      }

      _physiqueListener = _syncHomeWidgets;
      _notesListener = _syncHomeWidgets;
      _fitListener = () {
        _syncGymSideEffects();
        _syncHomeWidgets();
      };

      fit.onWidgetsShouldUpdate = _syncHomeWidgets;
      widget.state.addListener(_physiqueListener!);
      widget.notesState.addListener(_notesListener!);
      fit.addListener(_fitListener!);
    });
  }

  @override
  void dispose() {
    WidgetUpdateService.cancelScheduledSync();
    if (_physiqueListener != null) {
      widget.state.removeListener(_physiqueListener!);
    }
    if (_notesListener != null) {
      widget.notesState.removeListener(_notesListener!);
    }
    if (_fitListener != null) {
      fit.removeListener(_fitListener!);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        return MaterialApp(
          title: 'Velocity',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: widget.state.isDarkMode ? ThemeMode.dark : ThemeMode.light,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
            FlutterQuillLocalizations.delegate,
          ],
          supportedLocales: const [
            Locale('en', ''),
            ...AppLocalizations.supportedLocales,
            ...FlutterQuillLocalizations.supportedLocales,
          ],
          home: widget.state.settings.hasCompletedOnboarding
              ? AppNavigationShell(
                  notesState: widget.notesState,
                  physiqueState: widget.state,
                  stepsState: widget.stepsState,
                  calendarState: widget.calendarState,
                )
              : OnboardingScreen(
                  state: widget.state,
                  onFinish: () {
                    GymMigrationService.syncFromLegacyOnboarding(
                      widget.storage,
                    );
                  },
                ),
        );
      },
    );
  }
}
