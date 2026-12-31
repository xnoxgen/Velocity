import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/section_animated_background.dart';
import '../../data/models/step_record.dart';
import '../../state/steps_state.dart';
import 'widgets/steps_chart.dart';

class StepsScreen extends StatefulWidget {
  final StepsState stepsState;
  final bool isActive;

  const StepsScreen({
    super.key,
    required this.stepsState,
    this.isActive = false,
  });

  @override
  State<StepsScreen> createState() => _StepsScreenState();
}

class _StepsScreenState extends State<StepsScreen> {
  StepsPeriod _selectedPeriod = StepsPeriod.daily;
  bool _permissionCheckTriggered = false;

  @override
  void initState() {
    super.initState();
    widget.stepsState.initializePlatform();
    if (widget.isActive) {
      _maybePromptPermissions();
    }
  }

  @override
  void didUpdateWidget(covariant StepsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isActive && widget.isActive) {
      widget.stepsState.initializePlatform();
      _maybePromptPermissions();
    }
  }

  void _maybePromptPermissions() {
    if (_permissionCheckTriggered) return;
    _permissionCheckTriggered = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await widget.stepsState.initializePlatform(syncHealth: false);
      if (!mounted) return;
      final status = widget.stepsState.permissionStatus;
      if (!widget.stepsState.hasPromptedPermissions &&
          !status.allEssentialGranted) {
        await _showPermissionPromptDialog();
      }
    });
  }

  Future<void> _showPermissionPromptDialog() async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark
        ? AppColors.darkTextPrimary
        : AppColors.lightTextPrimary;
    final textMuted = isDark
        ? AppColors.darkTextSecondary
        : AppColors.lightTextSecondary;

    final shouldRequest = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(
              Icons.directions_walk_rounded,
              color: AppColors.crimson,
              size: 22,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Steps & Health Permissions',
                style: AppTypography.titleLarge.copyWith(
                  color: textPrimary,
                  fontSize: 18,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          'Allow Velocity to access physical activity (steps) and health data to automatically track your daily steps and display your Daily, Weekly, Monthly, and Yearly charts.',
          style: AppTypography.bodyMedium.copyWith(color: textMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Not Now'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Allow Access'),
          ),
        ],
      ),
    );

    if (shouldRequest == true) {
      await widget.stepsState.requestAllPermissions();
    } else {
      await widget.stepsState.markPermissionsPrompted();
    }
  }

  Future<void> _openGoalDialog() async {
    final controller = TextEditingController(
      text: widget.stepsState.dailyGoal.toString(),
    );
    final result = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Daily Step Goal',
          style: AppTypography.titleLarge.copyWith(fontSize: 18),
        ),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Target steps per day',
            hintText: '10000',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final parsed = int.tryParse(controller.text.trim());
              if (parsed != null && parsed >= 500) {
                Navigator.of(ctx).pop(parsed);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result != null) {
      await widget.stepsState.updateDailyGoal(result);
    }
  }

  Future<void> _openLogStepsDialog() async {
    final controller = TextEditingController(
      text: widget.stepsState.todaySteps.toString(),
    );
    final result = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Update Today\'s Steps',
          style: AppTypography.titleLarge.copyWith(fontSize: 18),
        ),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Total steps today',
            hintText: '8500',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final parsed = int.tryParse(controller.text.trim());
              if (parsed != null && parsed >= 0) {
                Navigator.of(ctx).pop(parsed);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result != null) {
      await widget.stepsState.setStepsForDate(DateTime.now(), result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.darkBackground : AppColors.lightBackground;
    final surfaceColor = isDark
        ? AppColors.darkSurface
        : AppColors.lightSurface;
    final elevatedColor = isDark
        ? AppColors.darkSurfaceElevated
        : AppColors.lightSurfaceElevated;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final textPrimary = isDark
        ? AppColors.darkTextPrimary
        : AppColors.lightTextPrimary;
    final textMuted = isDark
        ? AppColors.darkTextSecondary
        : AppColors.lightTextSecondary;

    return ListenableBuilder(
      listenable: widget.stepsState,
      builder: (context, _) {
        final state = widget.stepsState;
        final permissions = state.permissionStatus;
        final chartPoints = state.getChartPoints(_selectedPeriod);
        final targetValue = state.getTargetValueForPeriod(_selectedPeriod);
        final periodTotal = state.getTotalStepsForPeriod(_selectedPeriod);
        final periodAvg = state.getAverageStepsPerBucket(_selectedPeriod);
        final periodBest = state.getBestStepsForPeriod(_selectedPeriod);
        final numFmt = NumberFormat('#,###');

        return Scaffold(
          backgroundColor: bg,
          body: SectionAnimatedBackground(
            isActive: widget.isActive,
            child: SafeArea(
              bottom: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Top Header matching Project Toji style
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 16, 12),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'STEP TRACKER',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.labelSmall.copyWith(
                                      letterSpacing: 1.4,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.crimson.withAlpha(200),
                                      fontSize: 10.5,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    'Daily Steps',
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
                            IconButton(
                              icon: Icon(
                                Icons.verified_user_outlined,
                                size: 20,
                                color: permissions.allEssentialGranted
                                    ? AppColors.success
                                    : AppColors.crimson,
                              ),
                              tooltip: 'Steps & Health Permissions',
                              onPressed: _showPermissionPromptDialog,
                            ),
                            IconButton(
                              icon: Icon(
                                Icons.flag_outlined,
                                size: 20,
                                color: textMuted,
                              ),
                              tooltip: 'Daily Step Goal',
                              onPressed: _openGoalDialog,
                            ),
                          ],
                        ),
                      ),

                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Permissions Card (Steps & Health)
                              if (!permissions.stepsGranted ||
                                  !permissions.healthGranted) ...[
                                _buildPermissionsCard(
                                  state: state,
                                  permissions: permissions,
                                  surfaceColor: surfaceColor,
                                  elevatedColor: elevatedColor,
                                  borderColor: borderColor,
                                  textPrimary: textPrimary,
                                  textMuted: textMuted,
                                ),
                                const SizedBox(height: 14),
                              ],

                              // Daily Step Counter Card
                              Container(
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? const Color(0xFF141414)
                                      : surfaceColor,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: borderColor.withAlpha(150),
                                    width: 0.8,
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          'TODAY\'S STEPS',
                                          style: AppTypography.labelSmall
                                              .copyWith(
                                                color: textMuted,
                                                letterSpacing: 0.8,
                                              ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: state.isSensorActive
                                                ? AppColors.success.withValues(
                                                    alpha: 0.14,
                                                  )
                                                : elevatedColor,
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
                                            border: Border.all(
                                              color: state.isSensorActive
                                                  ? AppColors.success
                                                        .withValues(alpha: 0.4)
                                                  : borderColor,
                                            ),
                                          ),
                                          child: Text(
                                            state.isSensorActive
                                                ? 'SENSOR LIVE'
                                                : 'LOCAL TRACKER',
                                            style: AppTypography.labelSmall
                                                .copyWith(
                                                  fontSize: 9,
                                                  color: state.isSensorActive
                                                      ? AppColors.success
                                                      : textMuted,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.baseline,
                                      textBaseline: TextBaseline.alphabetic,
                                      children: [
                                        Text(
                                          numFmt.format(state.todaySteps),
                                          style: AppTypography.metricLarge
                                              .copyWith(
                                                color: textPrimary,
                                                fontSize: 36,
                                              ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          '/ ${numFmt.format(state.dailyGoal)} steps',
                                          style: AppTypography.bodyMedium
                                              .copyWith(
                                                color: textMuted,
                                                fontWeight: FontWeight.w600,
                                              ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(6),
                                      child: LinearProgressIndicator(
                                        value: state.todayProgress,
                                        minHeight: 8,
                                        backgroundColor: elevatedColor,
                                        valueColor:
                                            const AlwaysStoppedAnimation<Color>(
                                              AppColors.crimson,
                                            ),
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          '${(state.todayProgress * 100).round()}% of daily goal',
                                          style: AppTypography.bodyMedium
                                              .copyWith(
                                                color: textMuted,
                                                fontSize: 12,
                                              ),
                                        ),
                                        Text(
                                          state.remainingSteps == 0
                                              ? 'Goal achieved!'
                                              : '${numFmt.format(state.remainingSteps)} left',
                                          style: AppTypography.labelSmall
                                              .copyWith(
                                                color: state.remainingSteps == 0
                                                    ? AppColors.success
                                                    : AppColors.crimson,
                                                fontWeight: FontWeight.w700,
                                              ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 14),
                                    const Divider(height: 1),
                                    const SizedBox(height: 12),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: _buildMiniStat(
                                            label: 'CALORIES',
                                            value:
                                                '${state.estimatedCalories} kcal',
                                            textPrimary: textPrimary,
                                            textMuted: textMuted,
                                          ),
                                        ),
                                        Expanded(
                                          child: _buildMiniStat(
                                            label: 'DISTANCE',
                                            value:
                                                '${state.estimatedDistanceKm.toStringAsFixed(2)} km',
                                            textPrimary: textPrimary,
                                            textMuted: textMuted,
                                          ),
                                        ),
                                        Expanded(
                                          child: _buildMiniStat(
                                            label: 'GOAL STREAK',
                                            value:
                                                '${state.goalMetStreak} days',
                                            textPrimary: textPrimary,
                                            textMuted: textMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    Row(
                                      children: [
                                        _buildQuickAddChip(
                                          label: '+500',
                                          onTap: () => state.addSteps(500),
                                          elevatedColor: elevatedColor,
                                          borderColor: borderColor,
                                          textPrimary: textPrimary,
                                        ),
                                        const SizedBox(width: 8),
                                        _buildQuickAddChip(
                                          label: '+1,000',
                                          onTap: () => state.addSteps(1000),
                                          elevatedColor: elevatedColor,
                                          borderColor: borderColor,
                                          textPrimary: textPrimary,
                                        ),
                                        const Spacer(),
                                        TextButton.icon(
                                          onPressed: _openLogStepsDialog,
                                          icon: const Icon(
                                            Icons.edit_outlined,
                                            size: 16,
                                          ),
                                          label: const Text('Log Steps'),
                                          style: TextButton.styleFrom(
                                            foregroundColor: AppColors.crimson,
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 6,
                                            ),
                                            textStyle: AppTypography.labelSmall
                                                .copyWith(
                                                  fontWeight: FontWeight.w700,
                                                  fontSize: 12,
                                                ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),

                              // Period Filter Selector (Daily, Weekly, Monthly, Yearly)
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'STEP HISTORY',
                                    style: AppTypography.labelSmall.copyWith(
                                      color: textMuted,
                                      letterSpacing: 1.0,
                                      fontSize: 10.5,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.all(3),
                                    decoration: BoxDecoration(
                                      color: isDark
                                          ? const Color(0xFF121212)
                                          : surfaceColor,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: borderColor.withAlpha(160),
                                        width: 0.8,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: StepsPeriod.values.map((
                                        period,
                                      ) {
                                        final isSel = _selectedPeriod == period;
                                        return InkWell(
                                          onTap: () => setState(
                                            () => _selectedPeriod = period,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            7,
                                          ),
                                          child: AnimatedContainer(
                                            duration: const Duration(
                                              milliseconds: 180,
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 9,
                                              vertical: 5,
                                            ),
                                            decoration: BoxDecoration(
                                              color: isSel
                                                  ? (isDark
                                                        ? const Color(
                                                            0xFF1F1C14,
                                                          )
                                                        : AppColors.crimson
                                                              .withAlpha(28))
                                                  : Colors.transparent,
                                              borderRadius:
                                                  BorderRadius.circular(7),
                                              border: Border.all(
                                                color: isSel
                                                    ? AppColors.crimson
                                                          .withAlpha(90)
                                                    : Colors.transparent,
                                                width: 0.8,
                                              ),
                                            ),
                                            child: Text(
                                              period.label.toUpperCase(),
                                              style: AppTypography.labelSmall
                                                  .copyWith(
                                                    color: isSel
                                                        ? (isDark
                                                              ? AppColors
                                                                    .goldLight
                                                              : AppColors
                                                                    .goldDark)
                                                        : textMuted,
                                                    fontWeight: isSel
                                                        ? FontWeight.w700
                                                        : FontWeight.w500,
                                                    fontSize: 10,
                                                  ),
                                            ),
                                          ),
                                        );
                                      }).toList(),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),

                              // Step Graph Card (Daily / Weekly / Monthly / Yearly)
                              Container(
                                padding: const EdgeInsets.fromLTRB(
                                  18,
                                  18,
                                  18,
                                  12,
                                ),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? const Color(0xFF141414)
                                      : surfaceColor,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: borderColor.withAlpha(150),
                                    width: 0.8,
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          '${_selectedPeriod.label.toUpperCase()} STEP GRAPH',
                                          style: AppTypography.labelSmall
                                              .copyWith(
                                                color: textMuted,
                                                letterSpacing: 0.8,
                                              ),
                                        ),
                                        Text(
                                          'Tap or drag bars',
                                          style: AppTypography.labelSmall
                                              .copyWith(
                                                color: textMuted.withValues(
                                                  alpha: 0.7,
                                                ),
                                                fontSize: 10,
                                              ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    StepsChart(
                                      dataPoints: chartPoints,
                                      targetValue: targetValue,
                                      targetLabelPrefix:
                                          _selectedPeriod == StepsPeriod.daily
                                          ? 'Goal'
                                          : 'Target',
                                      height: 220,
                                    ),
                                    const SizedBox(height: 12),
                                    const Divider(height: 1),
                                    const SizedBox(height: 12),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: _buildMiniStat(
                                            label: 'PERIOD TOTAL',
                                            value: numFmt.format(periodTotal),
                                            textPrimary: textPrimary,
                                            textMuted: textMuted,
                                          ),
                                        ),
                                        Expanded(
                                          child: _buildMiniStat(
                                            label: 'AVERAGE',
                                            value: numFmt.format(periodAvg),
                                            textPrimary: textPrimary,
                                            textMuted: textMuted,
                                          ),
                                        ),
                                        Expanded(
                                          child: _buildMiniStat(
                                            label: 'BEST',
                                            value: numFmt.format(periodBest),
                                            textPrimary: textPrimary,
                                            textMuted: textMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildPermissionsCard({
    required StepsState state,
    required StepPermissionStatus permissions,
    required Color surfaceColor,
    required Color elevatedColor,
    required Color borderColor,
    required Color textPrimary,
    required Color textMuted,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark
            ? const Color(0xFF15130E)
            : surfaceColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.crimson.withValues(alpha: 0.35),
          width: 0.8,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.security_rounded,
                size: 18,
                color: AppColors.crimson,
              ),
              const SizedBox(width: 8),
              Text(
                'PERMISSIONS REQUIRED',
                style: AppTypography.labelSmall.copyWith(
                  color: AppColors.crimson,
                  letterSpacing: 0.8,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Grant Steps (Physical Activity) and Health permissions to enable live automatic step tracking and health history sync.',
            style: AppTypography.bodyMedium.copyWith(
              color: textMuted,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 12),
          _buildPermissionRow(
            title: 'Steps Permission',
            subtitle: 'Physical activity & step counter sensor',
            granted: permissions.stepsGranted,
            onRequest: state.requestStepsPermission,
            elevatedColor: elevatedColor,
            borderColor: borderColor,
            textPrimary: textPrimary,
            textMuted: textMuted,
          ),
          const SizedBox(height: 8),
          _buildPermissionRow(
            title: 'Health Permission',
            subtitle: permissions.healthConnectAvailable
                ? 'Body sensors & Health Connect steps'
                : 'Body & health sensor access',
            granted: permissions.healthGranted,
            onRequest: state.requestHealthPermission,
            elevatedColor: elevatedColor,
            borderColor: borderColor,
            textPrimary: textPrimary,
            textMuted: textMuted,
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: state.requestAllPermissions,
              child: const Text('Grant Steps & Health Permissions'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPermissionRow({
    required String title,
    required String subtitle,
    required bool granted,
    required Future<StepPermissionStatus> Function() onRequest,
    required Color elevatedColor,
    required Color borderColor,
    required Color textPrimary,
    required Color textMuted,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: elevatedColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          Icon(
            granted ? Icons.check_circle_rounded : Icons.error_outline_rounded,
            size: 18,
            color: granted ? AppColors.success : AppColors.warning,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTypography.bodyMedium.copyWith(
                    color: textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  subtitle,
                  style: AppTypography.labelSmall.copyWith(
                    color: textMuted,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
          if (granted)
            Text(
              'GRANTED',
              style: AppTypography.labelSmall.copyWith(
                color: AppColors.success,
                fontWeight: FontWeight.w700,
                fontSize: 10,
              ),
            )
          else
            TextButton(
              onPressed: onRequest,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text('Allow'),
            ),
        ],
      ),
    );
  }

  Widget _buildMiniStat({
    required String label,
    required String value,
    required Color textPrimary,
    required Color textMuted,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.labelSmall.copyWith(
            color: textMuted,
            fontSize: 10,
            letterSpacing: 0.6,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: AppTypography.titleMedium.copyWith(
            color: textPrimary,
            fontWeight: FontWeight.w700,
            fontSize: 15,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }

  Widget _buildQuickAddChip({
    required String label,
    required VoidCallback onTap,
    required Color elevatedColor,
    required Color borderColor,
    required Color textPrimary,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: elevatedColor,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: borderColor),
        ),
        child: Text(
          label,
          style: AppTypography.labelSmall.copyWith(
            color: textPrimary,
            fontWeight: FontWeight.w700,
            fontSize: 11,
          ),
        ),
      ),
    );
  }
}
