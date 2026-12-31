import 'package:flutter/foundation.dart';

import '../../gym/models/measure.dart';
import '../../gym/models/workout.dart';
import '../../gym/state/fit_state.dart';
import '../models/workout_session.dart';
import 'storage_service.dart';

class GymMigrationService {
  GymMigrationService._();

  /// Non-destructively seeds GymMane's local [fit] state from legacy Project Toji
  /// [StorageService] data when GymMane hasn't been onboarded yet, without
  /// deleting or modifying any existing Project Toji storage keys.
  static void migrateIfNeeded(StorageService legacyStorage) {
    if (fit.onboarded) return;

    final settings = legacyStorage.loadAppSettings();
    final legacyProfile = legacyStorage.loadUserProfile();
    final legacyMeasurements = legacyStorage.loadMeasurements();
    final legacySessions = legacyStorage.loadWorkoutSessions();

    final hasLegacyData =
        settings.hasCompletedOnboarding ||
        legacyProfile != null ||
        legacyMeasurements.isNotEmpty ||
        legacySessions.isNotEmpty;

    if (!hasLegacyData) return;

    try {
      if (legacyProfile != null) {
        if (legacyProfile.name.trim().isNotEmpty) {
          fit.profile.name = legacyProfile.name.trim();
        }
        fit.profile.sex = legacyProfile.sex.toLowerCase() == 'female'
            ? 'female'
            : 'male';
        fit.profile.age = legacyProfile.age.clamp(10, 90);
        fit.profile.heightCm = legacyProfile.heightCm.clamp(100, 250);
        fit.profile.weightKg = legacyProfile.currentWeightKg.clamp(30, 250);
      }

      if (legacyMeasurements.isNotEmpty && fit.measures.isEmpty) {
        for (final m in legacyMeasurements) {
          final mappedKey = switch (m.metricType) {
            'weight' => 'weight',
            'waist' => 'waist',
            'chest' => 'chest',
            'biceps' => 'arm',
            'shoulders' => 'shoulders',
            'forearms' => 'forearm',
            'thighs' => 'thigh',
            'calves' => 'calf',
            'neck' => 'neck',
            _ => null,
          };
          if (mappedKey == null || m.value <= 0) continue;
          if (mappedKey == 'weight') {
            fit.bodyweight.add(BodyweightEntry(m.date, m.value));
          } else {
            fit.measures.add(BodyMeasure(m.date, mappedKey, m.value));
          }
        }
      }

      if (legacySessions.isNotEmpty && fit.sessions.isEmpty) {
        for (final WorkoutSession s in legacySessions) {
          if (!s.isCompleted) continue;
          fit.checkins.add('${s.date.year}-${s.date.month}-${s.date.day}');
        }
      }

      if (settings.hasCompletedOnboarding) {
        fit.completeOnboarding();
      } else {
        fit.persistNow();
      }
    } catch (e) {
      debugPrint('GymMigrationService.migrateIfNeeded error: $e');
    }
  }

  /// Mirrors freshly submitted Project Toji onboarding profile values into [fit].
  static void syncFromLegacyOnboarding(StorageService legacyStorage) {
    final legacyProfile = legacyStorage.loadUserProfile();
    if (legacyProfile != null) {
      if (legacyProfile.name.trim().isNotEmpty) {
        fit.profile.name = legacyProfile.name.trim();
      }
      fit.profile.sex = legacyProfile.sex.toLowerCase() == 'female'
          ? 'female'
          : 'male';
      fit.profile.age = legacyProfile.age.clamp(10, 90);
      fit.profile.heightCm = legacyProfile.heightCm.clamp(100, 250);
      fit.profile.weightKg = legacyProfile.currentWeightKg.clamp(30, 250);
    }
    if (!fit.onboarded) {
      fit.completeOnboarding();
    } else {
      fit.persistNow();
    }
  }
}
