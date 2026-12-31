import 'dart:async';

import 'package:flutter/material.dart';
import 'package:home_widget/home_widget.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../data/services/reminder_notification_service.dart';
import '../../gym/app/gym_module.dart';
import '../../gym/services/supplement_reminder.dart';
import '../../gym/state/fit_state.dart' hide NotesState, StepsState;
import '../../state/calendar_state.dart';
import '../../state/notes_state.dart';
import '../../state/physique_state.dart';
import '../../state/steps_state.dart';
import '../calendar/calendar_screen.dart';
import '../notes/notes_screen.dart';
import '../steps/steps_screen.dart';

class AppNavigationShell extends StatefulWidget {
  final NotesState notesState;
  final PhysiqueState physiqueState;
  final StepsState stepsState;
  final CalendarState? calendarState;

  const AppNavigationShell({
    super.key,
    required this.notesState,
    required this.physiqueState,
    required this.stepsState,
    this.calendarState,
  });

  @override
  State<AppNavigationShell> createState() => _AppNavigationShellState();
}

class _AppNavigationShellState extends State<AppNavigationShell> {
  // Default destination after onboarding: 2 (Gym), keeping Notes, Calendar, Gym, Steps
  int _currentTopIndex = 2;

  final GlobalKey<NotesScreenState> _notesKey = GlobalKey<NotesScreenState>();
  final GlobalKey<CalendarScreenState> _calendarKey =
      GlobalKey<CalendarScreenState>();
  late final CalendarState _calendarState =
      widget.calendarState ?? CalendarState(null);

  StreamSubscription<Uri?>? _widgetSub;
  StreamSubscription<String?>? _notificationSub;

  bool get _isTestEnv {
    return WidgetsBinding.instance.runtimeType.toString().contains('Test');
  }

  @override
  void initState() {
    super.initState();

    if (!_isTestEnv) {
      try {
        // Check if application was launched from a home widget tap
        HomeWidget.initiallyLaunchedFromHomeWidget()
            .then((uri) {
              if (uri != null && mounted) _handleDeepLink(uri);
            })
            .catchError((e) {
              debugPrint('initiallyLaunchedFromHomeWidget error: $e');
            });

        // Listen for interactive home widget taps while app is in foreground/background
        _widgetSub = HomeWidget.widgetClicked.listen(
          (uri) {
            if (uri != null && mounted) _handleDeepLink(uri);
          },
          onError: (e) {
            debugPrint('widgetClicked stream error: $e');
          },
        );

        // Listen for reminder notification taps
        _notificationSub = ReminderNotificationService().onNotificationClicked
            .listen(
              (payload) {
                if (payload != null && mounted) {
                  _handleNotificationPayload(payload);
                }
              },
              onError: (e) {
                debugPrint('onNotificationClicked stream error: $e');
              },
            );
      } catch (e) {
        debugPrint('AppNavigationShell widget setup error: $e');
      }
    }
  }

  @override
  void dispose() {
    _widgetSub?.cancel();
    _notificationSub?.cancel();
    super.dispose();
  }

  void _onDestinationSelected(int index) {
    if (_currentTopIndex != index) {
      setState(() {
        _currentTopIndex = index;
      });
    }
  }

  void _handleDeepLink(Uri uri) {
    if (!mounted || uri.toString().isEmpty) {
      return;
    }
    final scheme = uri.scheme.toLowerCase();
    if (scheme != 'toji') {
      return;
    }
    final host = uri.host.toLowerCase();

    debugPrint('AppNavigationShell handling deep link: $uri (host: $host)');

    switch (host) {
      case 'workout':
        setState(() => _currentTopIndex = 2);
        fit.goHome();
        break;
      case 'gym':
        setState(() => _currentTopIndex = 2);
        fit.goHome();
        break;
      case 'streak':
        setState(() => _currentTopIndex = 2);
        fit.goProgress();
        break;
      case 'progress':
        setState(() => _currentTopIndex = 2);
        fit.goProgress();
        break;
      case 'notes':
        setState(() => _currentTopIndex = 0);
        break;
      case 'add_note':
        setState(() => _currentTopIndex = 0);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _notesKey.currentState?.openNoteEditor();
        });
        break;
      case 'reminder':
        setState(() => _currentTopIndex = 0);
        widget.notesState.setActiveModuleTab(1);
        break;
      case 'calendar':
        setState(() => _currentTopIndex = 1);
        break;
      case 'steps':
        setState(() => _currentTopIndex = 3);
        break;
      default:
        setState(() => _currentTopIndex = 2);
        break;
    }
  }

  void _handleNotificationPayload(String payload) {
    debugPrint('AppNavigationShell handling notification payload: $payload');
    if (payload.startsWith(SupplementReminder.payloadPrefix)) {
      setState(() => _currentTopIndex = 2);
      final ids = SupplementReminder.idsOf(payload);
      if (ids != null) {
        fit.openSupplements(ids);
      }
      return;
    }
    if (payload == 'test_alert') {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.check_circle_rounded, color: Color(0xFF22C55E)),
              SizedBox(width: 10),
              Text('Velocity alert received successfully!'),
            ],
          ),
          backgroundColor: const Color(0xFF1E1E1E),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
      return;
    }

    if (payload.startsWith('note:')) {
      final noteId = payload.substring('note:'.length);
      setState(() => _currentTopIndex = 0);
      widget.notesState.setActiveModuleTab(0);
      final note = widget.notesState.notes
          .where((n) => n.id == noteId)
          .firstOrNull;
      if (note != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _notesKey.currentState?.openNoteEditor(note);
        });
      }
    } else if (payload.startsWith('reminder:')) {
      setState(() => _currentTopIndex = 0);
      widget.notesState.setActiveModuleTab(1);
    } else if (payload.startsWith('calendar:')) {
      final eventId = payload.substring('calendar:'.length);
      final ev = _calendarState.getById(eventId);
      setState(() => _currentTopIndex = 1);
      if (ev != null) {
        _calendarState.selectDate(ev.dateTime);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _calendarKey.currentState?.openEventEditor(ev);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark
        ? AppColors.darkSurface
        : AppColors.lightSurface;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final textMuted = isDark
        ? AppColors.darkTextSecondary
        : AppColors.lightTextSecondary;

    final pages = [
      NotesScreen(
        key: _notesKey,
        notesState: widget.notesState,
        physiqueState: widget.physiqueState,
        isActive: _currentTopIndex == 0,
      ),
      CalendarScreen(
        key: _calendarKey,
        calendarState: _calendarState,
        isActive: _currentTopIndex == 1,
      ),
      GymModule(isActive: _currentTopIndex == 2),
      StepsScreen(
        stepsState: widget.stepsState,
        isActive: _currentTopIndex == 3,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWideScreen = constraints.maxWidth >= 768;

        if (isWideScreen) {
          // Desktop / Tablet layout with slim primary top-level rail on far left
          return Scaffold(
            body: Row(
              children: [
                NavigationRail(
                  backgroundColor: isDark
                      ? const Color(0xFF0B0B0B)
                      : surfaceColor,
                  selectedIndex: _currentTopIndex,
                  onDestinationSelected: _onDestinationSelected,
                  labelType: NavigationRailLabelType.all,
                  minWidth: 74,
                  useIndicator: true,
                  indicatorColor: AppColors.crimson.withAlpha(28),
                  selectedIconTheme: const IconThemeData(
                    color: AppColors.crimson,
                    size: 22,
                  ),
                  unselectedIconTheme: IconThemeData(
                    color: textMuted.withAlpha(170),
                    size: 21,
                  ),
                  selectedLabelTextStyle: AppTypography.labelSmall.copyWith(
                    color: AppColors.crimson,
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                  ),
                  unselectedLabelTextStyle: AppTypography.labelSmall.copyWith(
                    color: textMuted.withAlpha(170),
                    fontWeight: FontWeight.w500,
                    fontSize: 11,
                  ),
                  leading: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.asset(
                        'assets/img/velocity_logo.png',
                        width: 34,
                        height: 34,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.crimson,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'VEL',
                            style: TextStyle(
                              color: AppColors.onGold,
                              fontWeight: FontWeight.w900,
                              fontSize: 10,
                              letterSpacing: 1.4,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  destinations: const [
                    NavigationRailDestination(
                      icon: Icon(Icons.note_alt_outlined),
                      selectedIcon: Icon(Icons.note_alt_rounded),
                      label: Text('Notes'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.calendar_month_outlined),
                      selectedIcon: Icon(Icons.calendar_month_rounded),
                      label: Text('Calendar'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.fitness_center_outlined),
                      selectedIcon: Icon(Icons.fitness_center_rounded),
                      label: Text('Gym'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.directions_walk_outlined),
                      selectedIcon: Icon(Icons.directions_walk_rounded),
                      label: Text('Steps'),
                    ),
                  ],
                ),
                VerticalDivider(
                  width: 1,
                  color: isDark ? const Color(0xFF1B1B1B) : borderColor,
                ),
                Expanded(
                  child: IndexedStack(index: _currentTopIndex, children: pages),
                ),
              ],
            ),
          );
        }

        // Mobile layout: Clean obsidian dock with soft capsule active indicator
        final dockBg = isDark
            ? const Color(0xFF0A0A0A)
            : const Color(0xFFF7F4EC);
        final dockBorder = isDark
            ? const Color(0xFF1B1B1B)
            : borderColor.withAlpha(160);

        return Scaffold(
          body: IndexedStack(index: _currentTopIndex, children: pages),
          bottomNavigationBar: DecoratedBox(
            decoration: BoxDecoration(
              color: dockBg,
              border: Border(top: BorderSide(color: dockBorder, width: 0.7)),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _buildTopNavButton(
                        index: 0,
                        icon: Icons.note_alt_outlined,
                        activeIcon: Icons.note_alt_rounded,
                        label: 'Notes',
                        isSelected: _currentTopIndex == 0,
                        isDark: isDark,
                        textMuted: textMuted,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: _buildTopNavButton(
                        index: 1,
                        icon: Icons.calendar_month_outlined,
                        activeIcon: Icons.calendar_month_rounded,
                        label: 'Calendar',
                        isSelected: _currentTopIndex == 1,
                        isDark: isDark,
                        textMuted: textMuted,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: _buildTopNavButton(
                        index: 2,
                        icon: Icons.fitness_center_outlined,
                        activeIcon: Icons.fitness_center_rounded,
                        label: 'Gym',
                        isSelected: _currentTopIndex == 2,
                        isDark: isDark,
                        textMuted: textMuted,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: _buildTopNavButton(
                        index: 3,
                        icon: Icons.directions_walk_outlined,
                        activeIcon: Icons.directions_walk_rounded,
                        label: 'Steps',
                        isSelected: _currentTopIndex == 3,
                        isDark: isDark,
                        textMuted: textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTopNavButton({
    required int index,
    required IconData icon,
    required IconData activeIcon,
    required String label,
    required bool isSelected,
    required bool isDark,
    required Color textMuted,
  }) {
    final pillFill = isDark
        ? const Color(0xFF1A1710)
        : AppColors.crimson.withAlpha(32);
    final pillBorder = AppColors.crimson.withAlpha(isDark ? 90 : 120);
    final inactiveColor = isDark ? const Color(0xFF777777) : textMuted;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _onDestinationSelected(index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: isSelected ? pillFill : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? pillBorder : Colors.transparent,
            width: 0.8,
          ),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isSelected ? activeIcon : icon,
                size: 17,
                color: isSelected ? AppColors.crimson : inactiveColor,
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: AppTypography.labelSmall.copyWith(
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  fontSize: 12,
                  color: isSelected
                      ? (isDark ? AppColors.goldLight : AppColors.goldDark)
                      : inactiveColor,
                  letterSpacing: 0.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
