enum StepsPeriod {
  daily('Daily'),
  weekly('Weekly'),
  monthly('Monthly'),
  yearly('Yearly');

  final String label;
  const StepsPeriod(this.label);
}

class StepDayRecord {
  final String dateKey;
  final int steps;
  final int goal;
  final DateTime updatedAt;

  const StepDayRecord({
    required this.dateKey,
    required this.steps,
    required this.goal,
    required this.updatedAt,
  });

  StepDayRecord copyWith({
    String? dateKey,
    int? steps,
    int? goal,
    DateTime? updatedAt,
  }) {
    return StepDayRecord(
      dateKey: dateKey ?? this.dateKey,
      steps: steps ?? this.steps,
      goal: goal ?? this.goal,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'dateKey': dateKey,
      'steps': steps,
      'goal': goal,
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory StepDayRecord.fromJson(Map<String, dynamic> json) {
    return StepDayRecord(
      dateKey: json['dateKey'] as String? ?? '',
      steps: (json['steps'] as num?)?.toInt() ?? 0,
      goal: (json['goal'] as num?)?.toInt() ?? 10000,
      updatedAt:
          DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class StepPermissionStatus {
  final bool stepsGranted;
  final bool healthGranted;
  final bool bodySensorsGranted;
  final bool healthConnectGranted;
  final bool healthConnectAvailable;
  final bool hasStepSensor;

  const StepPermissionStatus({
    this.stepsGranted = false,
    this.healthGranted = false,
    this.bodySensorsGranted = false,
    this.healthConnectGranted = false,
    this.healthConnectAvailable = false,
    this.hasStepSensor = false,
  });

  bool get allEssentialGranted => stepsGranted && healthGranted;

  factory StepPermissionStatus.fromMap(Map<Object?, Object?>? map) {
    if (map == null) return const StepPermissionStatus();
    return StepPermissionStatus(
      stepsGranted: map['stepsGranted'] == true,
      healthGranted: map['healthGranted'] == true,
      bodySensorsGranted: map['bodySensorsGranted'] == true,
      healthConnectGranted: map['healthConnectGranted'] == true,
      healthConnectAvailable: map['healthConnectAvailable'] == true,
      hasStepSensor: map['hasStepSensor'] == true,
    );
  }
}

class StepChartPoint {
  final DateTime date;
  final int steps;
  final String axisLabel;
  final String tooltipTitle;
  final bool isCurrent;

  const StepChartPoint({
    required this.date,
    required this.steps,
    required this.axisLabel,
    required this.tooltipTitle,
    this.isCurrent = false,
  });
}
