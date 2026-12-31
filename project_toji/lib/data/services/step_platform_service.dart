import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../models/step_record.dart';

class StepSensorEvent {
  final bool isCounter;
  final int value;

  const StepSensorEvent({required this.isCounter, required this.value});
}

class StepPlatformService {
  static const MethodChannel _methodChannel = MethodChannel(
    'com.kavya.project_toji/steps',
  );
  static const EventChannel _eventChannel = EventChannel(
    'com.kavya.project_toji/steps_stream',
  );

  bool get _isTestEnv =>
      WidgetsBinding.instance.runtimeType.toString().contains('Test');

  Future<StepPermissionStatus> getPermissionStatus() async {
    if (_isTestEnv) return const StepPermissionStatus();
    try {
      final result = await _methodChannel.invokeMethod<Map<Object?, Object?>>(
        'getPermissionStatus',
      );
      return StepPermissionStatus.fromMap(result);
    } on MissingPluginException {
      return const StepPermissionStatus();
    } on PlatformException catch (e) {
      debugPrint('getPermissionStatus error: $e');
      return const StepPermissionStatus();
    }
  }

  Future<StepPermissionStatus> requestStepsPermission() async {
    if (_isTestEnv) return const StepPermissionStatus();
    try {
      final result = await _methodChannel.invokeMethod<Map<Object?, Object?>>(
        'requestStepsPermission',
      );
      return StepPermissionStatus.fromMap(result);
    } on MissingPluginException {
      return const StepPermissionStatus();
    } on PlatformException catch (e) {
      debugPrint('requestStepsPermission error: $e');
      return await getPermissionStatus();
    }
  }

  Future<StepPermissionStatus> requestHealthPermission() async {
    if (_isTestEnv) return const StepPermissionStatus();
    try {
      final result = await _methodChannel.invokeMethod<Map<Object?, Object?>>(
        'requestHealthPermission',
      );
      return StepPermissionStatus.fromMap(result);
    } on MissingPluginException {
      return const StepPermissionStatus();
    } on PlatformException catch (e) {
      debugPrint('requestHealthPermission error: $e');
      return await getPermissionStatus();
    }
  }

  Future<StepPermissionStatus> requestAllPermissions() async {
    if (_isTestEnv) return const StepPermissionStatus();
    try {
      final result = await _methodChannel.invokeMethod<Map<Object?, Object?>>(
        'requestAllPermissions',
      );
      return StepPermissionStatus.fromMap(result);
    } on MissingPluginException {
      return const StepPermissionStatus();
    } on PlatformException catch (e) {
      debugPrint('requestAllPermissions error: $e');
      return await getPermissionStatus();
    }
  }

  Future<bool> startStepSensor() async {
    if (_isTestEnv) return false;
    try {
      final started = await _methodChannel.invokeMethod<bool>(
        'startStepSensor',
      );
      return started ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException catch (e) {
      debugPrint('startStepSensor error: $e');
      return false;
    }
  }

  Future<void> stopStepSensor() async {
    if (_isTestEnv) return;
    try {
      await _methodChannel.invokeMethod<void>('stopStepSensor');
    } catch (_) {}
  }

  Future<int?> readTodayHealthSteps() async {
    if (_isTestEnv) return null;
    try {
      final val = await _methodChannel.invokeMethod<num>(
        'readTodayHealthSteps',
      );
      return val?.toInt();
    } on MissingPluginException {
      return null;
    } on PlatformException catch (e) {
      debugPrint('readTodayHealthSteps error: $e');
      return null;
    }
  }

  Future<Map<String, int>> readHealthStepsHistory({int days = 14}) async {
    if (_isTestEnv) return {};
    try {
      final raw = await _methodChannel.invokeMethod<Map<Object?, Object?>>(
        'readHealthStepsHistory',
        {'days': days},
      );
      if (raw == null) return {};
      final out = <String, int>{};
      for (final entry in raw.entries) {
        final key = entry.key?.toString();
        final value = entry.value;
        if (key != null && value is num) {
          out[key] = value.toInt();
        }
      }
      return out;
    } on MissingPluginException {
      return {};
    } on PlatformException catch (e) {
      debugPrint('readHealthStepsHistory error: $e');
      return {};
    }
  }

  Future<void> openAppSettings() async {
    if (_isTestEnv) return;
    try {
      await _methodChannel.invokeMethod<void>('openAppSettings');
    } catch (_) {}
  }

  Stream<StepSensorEvent> get stepEvents {
    if (_isTestEnv) return const Stream.empty();
    return _eventChannel.receiveBroadcastStream().map((event) {
      if (event is Map) {
        final type = event['type']?.toString();
        if (type == 'counter') {
          final val = (event['value'] as num?)?.toInt() ?? 0;
          return StepSensorEvent(isCounter: true, value: val);
        } else if (type == 'detector') {
          final delta = (event['delta'] as num?)?.toInt() ?? 1;
          return StepSensorEvent(isCounter: false, value: delta);
        }
      }
      return const StepSensorEvent(isCounter: false, value: 0);
    });
  }
}
