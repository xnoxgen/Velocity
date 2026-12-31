import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/models/step_record.dart';

class StepsChart extends StatefulWidget {
  final List<StepChartPoint> dataPoints;
  final double? targetValue;
  final String targetLabelPrefix;
  final double height;

  const StepsChart({
    super.key,
    required this.dataPoints,
    this.targetValue,
    this.targetLabelPrefix = 'Goal',
    this.height = 220,
  });

  @override
  State<StepsChart> createState() => _StepsChartState();
}

class _StepsChartState extends State<StepsChart> {
  int? _selectedIndex;

  @override
  void didUpdateWidget(covariant StepsChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_selectedIndex != null && _selectedIndex! >= widget.dataPoints.length) {
      _selectedIndex = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (widget.dataPoints.isEmpty) {
      return Container(
        height: widget.height,
        alignment: Alignment.center,
        child: Text(
          'No step records in this period',
          style: AppTypography.bodyMedium.copyWith(
            color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        return GestureDetector(
          onTapDown: (details) =>
              _handleTouch(details.localPosition, constraints.maxWidth),
          onPanDown: (details) =>
              _handleTouch(details.localPosition, constraints.maxWidth),
          onPanUpdate: (details) =>
              _handleTouch(details.localPosition, constraints.maxWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_selectedIndex != null &&
                  _selectedIndex! < widget.dataPoints.length) ...[
                _buildTooltip(widget.dataPoints[_selectedIndex!], isDark),
              ] else ...[
                const SizedBox(height: 24),
              ],
              SizedBox(
                height: widget.height - 24,
                child: RepaintBoundary(
                  child: CustomPaint(
                    size: Size(constraints.maxWidth, widget.height - 24),
                    painter: _StepsBarPainter(
                      dataPoints: widget.dataPoints,
                      targetValue: widget.targetValue,
                      targetLabelPrefix: widget.targetLabelPrefix,
                      selectedIndex: _selectedIndex,
                      isDark: isDark,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _handleTouch(Offset localPosition, double width) {
    if (widget.dataPoints.isEmpty) return;
    const paddingL = 40.0;
    const paddingR = 12.0;
    final plotWidth = width - paddingL - paddingR;
    if (plotWidth <= 0) return;

    final x = (localPosition.dx - paddingL).clamp(0.0, plotWidth - 0.001);
    final slotWidth = plotWidth / widget.dataPoints.length;
    final index = (x / slotWidth).floor().clamp(
      0,
      widget.dataPoints.length - 1,
    );
    if (_selectedIndex == index) return;
    setState(() {
      _selectedIndex = index;
    });
  }

  Widget _buildTooltip(StepChartPoint point, bool isDark) {
    final formatted = NumberFormat('#,###').format(point.steps);
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: isDark
                  ? AppColors.darkSurfaceElevated
                  : AppColors.lightSurfaceElevated,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                width: 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${point.tooltipTitle} : ',
                  style: AppTypography.labelSmall.copyWith(
                    color: isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.lightTextSecondary,
                    fontSize: 11,
                  ),
                ),
                Text(
                  '$formatted steps',
                  style: AppTypography.labelSmall.copyWith(
                    color: AppColors.crimson,
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StepsBarPainter extends CustomPainter {
  final List<StepChartPoint> dataPoints;
  final double? targetValue;
  final String targetLabelPrefix;
  final int? selectedIndex;
  final bool isDark;

  _StepsBarPainter({
    required this.dataPoints,
    this.targetValue,
    required this.targetLabelPrefix,
    this.selectedIndex,
    required this.isDark,
  });

  String _formatAxisNumber(double val) {
    if (val >= 1000000) {
      return '${(val / 1000000).toStringAsFixed(1)}M';
    }
    if (val >= 1000) {
      final k = val / 1000;
      return k % 1 == 0 ? '${k.toInt()}k' : '${k.toStringAsFixed(1)}k';
    }
    return val.toInt().toString();
  }

  @override
  void paint(Canvas canvas, Size size) {
    const paddingL = 40.0;
    const paddingR = 12.0;
    const paddingT = 16.0;
    const paddingB = 26.0;

    final plotWidth = size.width - paddingL - paddingR;
    final plotHeight = size.height - paddingT - paddingB;
    if (plotWidth <= 0 || plotHeight <= 0 || dataPoints.isEmpty) return;

    double maxY = dataPoints
        .map((p) => p.steps.toDouble())
        .fold<double>(0.0, math.max);
    if (targetValue != null && targetValue! > 0) {
      maxY = math.max(maxY, targetValue!);
    }
    if (maxY <= 0) {
      maxY = 10000.0;
    } else {
      maxY *= 1.15;
    }

    final gridPaint = Paint()
      ..color = isDark
          ? AppColors.darkBorderSubtle
          : AppColors.lightBorderSubtle
      ..strokeWidth = 1;

    final textStyle = AppTypography.labelSmall.copyWith(
      color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
      fontSize: 10,
    );

    const gridLines = 3;
    for (int i = 0; i <= gridLines; i++) {
      final ratio = i / gridLines;
      final y = paddingT + (plotHeight * (1 - ratio));
      final val = maxY * ratio;

      canvas.drawLine(
        Offset(paddingL, y),
        Offset(size.width - paddingR, y),
        gridPaint,
      );

      final textPainter = TextPainter(
        text: TextSpan(text: _formatAxisNumber(val), style: textStyle),
        textDirection: TextDirection.ltr,
      )..layout();
      textPainter.paint(
        canvas,
        Offset(paddingL - textPainter.width - 6, y - (textPainter.height / 2)),
      );
    }

    if (targetValue != null && targetValue! > 0 && targetValue! <= maxY) {
      final targetY = paddingT + plotHeight * (1 - (targetValue! / maxY));
      final targetPaint = Paint()
        ..color = AppColors.crimson.withValues(alpha: 0.55)
        ..strokeWidth = 1.2
        ..style = PaintingStyle.stroke;

      _drawDashedLine(
        canvas,
        Offset(paddingL, targetY),
        Offset(size.width - paddingR, targetY),
        targetPaint,
      );

      final targetText =
          '$targetLabelPrefix ${NumberFormat('#,###').format(targetValue!.round())}';
      final tp = TextPainter(
        text: TextSpan(
          text: targetText,
          style: textStyle.copyWith(
            color: AppColors.crimson,
            fontSize: 9,
            fontWeight: FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset(
          size.width - paddingR - tp.width,
          math.max(0, targetY - tp.height - 2),
        ),
      );
    }

    final count = dataPoints.length;
    final slotWidth = plotWidth / count;
    final barWidth = (slotWidth * 0.56).clamp(6.0, 28.0);
    final baselineY = paddingT + plotHeight;
    final emptyBarColor = isDark ? AppColors.darkBorder : AppColors.lightBorder;

    final labelStride = slotWidth < 26 ? 3 : (slotWidth < 40 ? 2 : 1);

    for (int i = 0; i < count; i++) {
      final point = dataPoints[i];
      final centerX = paddingL + (slotWidth * i) + (slotWidth / 2);
      final isSelected = selectedIndex == i;

      if (point.steps <= 0) {
        final emptyRect = RRect.fromRectAndRadius(
          Rect.fromLTWH(centerX - (barWidth / 2), baselineY - 3, barWidth, 3),
          const Radius.circular(2),
        );
        canvas.drawRRect(
          emptyRect,
          Paint()
            ..color = isSelected
                ? AppColors.crimson.withValues(alpha: 0.5)
                : emptyBarColor,
        );
      } else {
        final rawHeight = (point.steps / maxY) * plotHeight;
        final barHeight = rawHeight.clamp(4.0, plotHeight);
        final topY = baselineY - barHeight;

        final color = isSelected || point.isCurrent
            ? AppColors.crimson
            : AppColors.crimson.withValues(alpha: 0.65);

        final rect = RRect.fromRectAndCorners(
          Rect.fromLTWH(centerX - (barWidth / 2), topY, barWidth, barHeight),
          topLeft: const Radius.circular(4),
          topRight: const Radius.circular(4),
        );
        canvas.drawRRect(rect, Paint()..color = color);
      }

      final shouldDrawLabel =
          (i % labelStride == 0) || (i == count - 1 && labelStride == 1);
      if (shouldDrawLabel) {
        final labelStyle = point.isCurrent
            ? textStyle.copyWith(
                color: AppColors.crimson,
                fontWeight: FontWeight.w700,
              )
            : textStyle;
        final tp = TextPainter(
          text: TextSpan(text: point.axisLabel, style: labelStyle),
          textAlign: TextAlign.center,
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(
          canvas,
          Offset(centerX - (tp.width / 2), size.height - paddingB + 6),
        );
      }
    }
  }

  void _drawDashedLine(Canvas canvas, Offset p1, Offset p2, Paint paint) {
    const dashWidth = 4.0;
    const dashSpace = 4.0;
    double currentX = p1.dx;
    while (currentX < p2.dx) {
      canvas.drawLine(
        Offset(currentX, p1.dy),
        Offset(math.min(currentX + dashWidth, p2.dx), p1.dy),
        paint,
      );
      currentX += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant _StepsBarPainter oldDelegate) {
    return oldDelegate.selectedIndex != selectedIndex ||
        oldDelegate.dataPoints != dataPoints ||
        oldDelegate.targetValue != targetValue ||
        oldDelegate.isDark != isDark;
  }
}
