import 'package:flutter/foundation.dart'
    show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:flutter/services.dart';
import 'accelerometer_sample.dart';
import 'accelerometer_source.dart';

/// Implémentation Android connectée à `SensorBridge.kt` via EventChannel/MethodChannel.
class AndroidSensorSource implements AccelerometerSource {
  static const MethodChannel _controlChannel =
      MethodChannel('com.example.stepquest/sensors_control');
  static const EventChannel _accelChannel =
      EventChannel('com.example.stepquest/accelerometer');

  bool get _isAndroid => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<bool> hasAccelerometer() async {
    if (!_isAndroid) return false;
    try {
      final result = await _controlChannel.invokeMethod<bool>('hasAccelerometer');
      return result == true;
    } catch (_) {
      return false;
    }
  }

  @override
  Stream<AccelerometerSample> stream({
    SensorSamplingRate rate = SensorSamplingRate.game,
  }) {
    if (!_isAndroid) {
      return const Stream<AccelerometerSample>.empty();
    }
    return _accelChannel.receiveBroadcastStream({'rate': rate.name}).map((event) {
      final list = event as List;
      return AccelerometerSample(
        timestampNs: (list[0] as num).toInt(),
        x: (list[1] as num).toDouble(),
        y: (list[2] as num).toDouble(),
        z: (list[3] as num).toDouble(),
      );
    });
  }

  @override
  Future<void> setKeepScreenOn(bool enabled) async {
    if (!_isAndroid) return;
    try {
      await _controlChannel.invokeMethod<void>(
        'setKeepScreenOn',
        {'enabled': enabled},
      );
    } catch (_) {}
  }

  static Future<void> vibrate({int durationMs = 40, int amplitude = 180}) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _controlChannel.invokeMethod<void>('vibrate', {
        'durationMs': durationMs,
        'amplitude': amplitude,
      });
    } catch (_) {}
  }

  static Future<void> vibratePattern(List<int> timings) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _controlChannel.invokeMethod<void>('vibratePattern', {
        'timings': timings,
      });
    } catch (_) {}
  }

  static Future<void> playTone(String kind) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _controlChannel.invokeMethod<void>('playTone', {'kind': kind});
    } catch (_) {}
  }
}
