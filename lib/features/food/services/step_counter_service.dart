import 'dart:async';
import 'package:flutter/services.dart';

class StepCounterService {
  static const MethodChannel _method =
      MethodChannel('com.example.stepquest/sensors_control');
  static const EventChannel _steps =
      EventChannel('com.example.stepquest/step_counter');

  Future<bool> hasStepCounter() async {
    try {
      return await _method.invokeMethod<bool>('hasStepCounter') ?? false;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> hasPermission() async {
    try {
      return await _method.invokeMethod<bool>(
            'hasActivityRecognitionPermission',
          ) ??
          false;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> requestPermission() async {
    try {
      return await _method.invokeMethod<bool>(
            'requestActivityRecognitionPermission',
          ) ??
          false;
    } on PlatformException {
      return false;
    }
  }

  Stream<int> stepCount() {
    return _steps.receiveBroadcastStream().map((event) => (event as num).toInt());
  }
}
