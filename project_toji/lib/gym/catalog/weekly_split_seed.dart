import '../models/workout.dart';

/// Current weekly schedule seed version stored in [FitState.scheduleVersion].
const int kCurrentScheduleVersion = 1;

/// Deterministic routine IDs for the Monday-Saturday weekly split (Sunday = Rest).
class WeeklySplitIds {
  WeeklySplitIds._();

  static const String groupName = 'Weekly Schedule';

  static const String mondayLegs = 'sched_mon_legs';
  static const String tuesdayChest = 'sched_tue_chest';
  static const String wednesdayShoulders = 'sched_wed_shoulders';
  static const String thursdayBack = 'sched_thu_back';
  static const String fridayArms = 'sched_fri_arms';
  static const String saturdayCardio = 'sched_sat_cardio';

  static const Map<int, String> weekdayRoutineIds = {
    DateTime.monday: mondayLegs,
    DateTime.tuesday: tuesdayChest,
    DateTime.wednesday: wednesdayShoulders,
    DateTime.thursday: thursdayBack,
    DateTime.friday: fridayArms,
    DateTime.saturday: saturdayCardio,
  };

  static const Set<String> allIds = {
    mondayLegs,
    tuesdayChest,
    wednesdayShoulders,
    thursdayBack,
    fridayArms,
    saturdayCardio,
  };
}

/// Builds a fresh copy of the 6 training routines for Monday-Saturday (Sunday = Rest).
List<Routine> buildWeeklySplitRoutines() {
  return [
    // MONDAY - LEGS (8 exercises; preserves duplicate Sumo Squats)
    Routine(
      WeeklySplitIds.mondayLegs,
      'Legs',
      [
        'dumbbell-squat',
        'RRWFUcw',
        '7zdxRTl',
        'leg-extension',
        'dumbbell-sumo-squat',
        'dumbbell-sumo-squat#2',
        'seated-leg-curl',
        '8ozhUIZ',
      ],
      focus: 'Legs',
      group: WeeklySplitIds.groupName,
      color: 0,
      labels: {
        'dumbbell-squat': 'Squats DB',
        'RRWFUcw': 'Lunges',
        '7zdxRTl': 'Leg Press',
        'leg-extension': 'Leg Extension',
        'dumbbell-sumo-squat': 'Sumo Squats',
        'dumbbell-sumo-squat#2': 'Sumo Squats',
        'seated-leg-curl': 'Leg Curl',
        '8ozhUIZ': 'Calf Raise',
      },
      activities: const [
        RoutineActivity(
          id: 'mon_cardio',
          title: 'Cardio – 10 minutes',
          kind: 'cardio',
        ),
        RoutineActivity(
          id: 'mon_stretch',
          title: 'Full Body Stretching',
          kind: 'stretch',
        ),
      ],
    ),

    // TUESDAY - CHEST (4 exercises)
    Routine(
      WeeklySplitIds.tuesdayChest,
      'Chest',
      ['ns0SIbU', 'SpYC0Kp', 'DwhEmmE', 'incline-dumbbell-hammer-press'],
      focus: 'Chest',
      group: WeeklySplitIds.groupName,
      color: 1,
      labels: {
        'ns0SIbU': 'Incline Bench DB/BB',
        'SpYC0Kp': 'Flat Bench DB/BB',
        'DwhEmmE': 'Decline Bench / Cable',
        'incline-dumbbell-hammer-press': 'Incline Bench Close DB Press',
      },
      activities: const [
        RoutineActivity(
          id: 'tue_abs',
          title: 'Abs – Any 3 to 4 exercises',
          kind: 'abs',
          optional: true,
        ),
        RoutineActivity(
          id: 'tue_cardio',
          title: 'Cardio – 15 minutes',
          kind: 'cardio',
        ),
        RoutineActivity(
          id: 'tue_stretch',
          title: 'Full Body Stretching',
          kind: 'stretch',
        ),
      ],
    ),

    // WEDNESDAY - SHOULDERS (7 exercises)
    Routine(
      WeeklySplitIds.wednesdayShoulders,
      'Shoulders',
      [
        'A6wtbuL',
        'DsgkuIt',
        '3eGE2JC',
        'upright-row',
        'face-pull',
        'aqvSOQE',
        'NJzBsGJ',
      ],
      focus: 'Shoulders',
      group: WeeklySplitIds.groupName,
      color: 2,
      labels: {
        'A6wtbuL': 'Overhead Press DB/BB',
        'DsgkuIt': 'Side Lateral DB/Cable',
        '3eGE2JC': 'Front Raise DB/Plates/Cable',
        'upright-row': 'Upright Row BB/DB/Cable',
        'face-pull': 'Face Pull Cable',
        'aqvSOQE': 'Reverse Fly',
        'NJzBsGJ': 'Side Shrugs DB/BB',
      },
      activities: const [
        RoutineActivity(
          id: 'wed_abs',
          title: 'Abs – Any 3 to 4 exercises',
          kind: 'abs',
          optional: true,
        ),
        RoutineActivity(
          id: 'wed_cardio',
          title: 'Cardio – 15 minutes',
          kind: 'cardio',
        ),
        RoutineActivity(
          id: 'wed_stretch',
          title: 'Full Body Stretching',
          kind: 'stretch',
        ),
      ],
    ),

    // THURSDAY - BACK (6 exercises)
    Routine(
      WeeklySplitIds.thursdayBack,
      'Back',
      [
        'eZyBC3j',
        'wide-grip-lat-pulldown',
        'BJ0Hz5L',
        'fUBheHs',
        'close-grip-lat-pulldown',
        'NJzBsGJ',
      ],
      focus: 'Back',
      group: WeeklySplitIds.groupName,
      color: 3,
      labels: {
        'eZyBC3j': 'Bent Over Row Pronated Grip DB/BB',
        'wide-grip-lat-pulldown': 'Lat Pulldown Wide Grip',
        'BJ0Hz5L': 'Bent Over Supinated Grip DB/BB',
        'fUBheHs': 'Seated Row Wide Grip',
        'close-grip-lat-pulldown': 'Lat Pulldown Close Grip',
        'NJzBsGJ': 'DB Shrugs',
      },
      activities: const [
        RoutineActivity(
          id: 'thu_cardio',
          title: 'Cardio – 15 minutes',
          kind: 'cardio',
        ),
        RoutineActivity(
          id: 'thu_stretch',
          title: 'Full Body Stretching',
          kind: 'stretch',
        ),
      ],
    ),

    // FRIDAY - BICEPS & TRICEPS (10 exercises: 5 Biceps + 5 Triceps)
    Routine(
      WeeklySplitIds.fridayArms,
      'Biceps & Triceps',
      [
        'NbVPDMW',
        '25GPyDY',
        'incline-dumbbell-curl',
        'G08RZcQ',
        'slDvUAU',
        '3ZflifB',
        'single-arm-dumbbell-tricep-extension',
        'v-bar-pushdown',
        'table-triceps',
        'PdmaD0N',
      ],
      focus: 'Biceps & Triceps',
      group: WeeklySplitIds.groupName,
      color: 4,
      labels: {
        'NbVPDMW': 'DB Curl',
        '25GPyDY': 'BB Curl',
        'incline-dumbbell-curl': 'Incline DB Curl',
        'G08RZcQ': 'Cable Curl',
        'slDvUAU': 'Hammer Curl DB/Cable',
        '3ZflifB': 'Pushdown Cable',
        'single-arm-dumbbell-tricep-extension': 'DB One Arm Extension',
        'v-bar-pushdown': 'Pushdown Cable V-Shape Grip',
        'table-triceps': 'Table Triceps',
        'PdmaD0N': 'DB Extension/Cable',
      },
      slotGroups: {'NbVPDMW': 'Biceps', '3ZflifB': 'Triceps'},
      activities: const [
        RoutineActivity(
          id: 'fri_cardio',
          title: 'Cardio – 10 minutes',
          kind: 'cardio',
        ),
        RoutineActivity(
          id: 'fri_stretch',
          title: 'Full Body Stretching',
          kind: 'stretch',
        ),
      ],
    ),

    // SATURDAY - CARDIO (2 timed cardio exercises)
    Routine(
      WeeklySplitIds.saturdayCardio,
      'Cardio',
      ['running', 'elliptical'],
      focus: 'Cardio',
      group: WeeklySplitIds.groupName,
      color: 5,
      labels: {
        'running': 'Treadmill – 20 minutes',
        'elliptical': 'Cross Trainer – 15 minutes',
      },
      sets: {'running': 1, 'elliptical': 1},
      plan: {
        'running': const [PlannedSet(sec: 20 * 60)],
        'elliptical': const [PlannedSet(sec: 15 * 60)],
      },
      activities: const [
        RoutineActivity(
          id: 'sat_abs',
          title: 'Abs Workout – Any 4 to 5 exercises',
          kind: 'abs',
          optional: true,
        ),
        RoutineActivity(
          id: 'sat_stretch',
          title: 'Full Body Stretching',
          kind: 'stretch',
        ),
      ],
    ),
  ];
}
