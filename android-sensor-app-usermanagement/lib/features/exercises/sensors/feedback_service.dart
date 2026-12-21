import 'package:flutter/services.dart';
import 'android_sensor_source.dart';

/// Service de retour sonore et haptique avec interrupteur Muet.
class ExerciseFeedbackService {
  bool soundEnabled;

  ExerciseFeedbackService({this.soundEnabled = true});

  Future<void> countdownTick() async {
    await AndroidSensorSource.vibrate(durationMs: 25, amplitude: 120);
    if (soundEnabled) {
      await AndroidSensorSource.playTone('countdown');
    }
  }

  Future<void> goSignal() async {
    await AndroidSensorSource.vibrate(durationMs: 90, amplitude: 220);
    if (soundEnabled) {
      await AndroidSensorSource.playTone('go');
    }
  }

  Future<void> perfectZoneEntered() async {
    HapticFeedback.selectionClick();
    if (soundEnabled) {
      await AndroidSensorSource.playTone('success');
    }
  }

  Future<void> shakePenalty() async {
    await AndroidSensorSource.vibratePattern([0, 90, 50, 90]);
    if (soundEnabled) {
      await AndroidSensorSource.playTone('warning');
    }
  }

  Future<void> driftWarning() async {
    await AndroidSensorSource.vibrate(durationMs: 45, amplitude: 150);
  }

  Future<void> sessionComplete({required bool valid}) async {
    if (valid) {
      await AndroidSensorSource.vibratePattern([0, 60, 60, 120]);
      if (soundEnabled) {
        await AndroidSensorSource.playTone('complete');
      }
    } else {
      await AndroidSensorSource.vibratePattern([0, 160, 80, 160]);
      if (soundEnabled) {
        await AndroidSensorSource.playTone('warning');
      }
    }
  }
}
