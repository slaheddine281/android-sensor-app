import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:stepquest/features/exercises/detectors/guardian_balance_detector.dart';
import 'package:stepquest/features/exercises/gamification/gamification_engine.dart';
import 'package:stepquest/features/exercises/models/exercise_session.dart';
import 'package:stepquest/features/exercises/sensors/accelerometer_sample.dart';
import 'package:stepquest/features/exercises/sensors/calibration_collector.dart';

void main() {
  const baseline = CalibrationBaseline.fallbackPortrait;
  const stepNs = 20000000; // 50 Hz (20 ms)

  group('GuardianBalanceDetector', () {
    test('steady phone completes round with 3 stars and 1 Hz ghost checkpoints', () {
      final config = GuardianBalanceConfig.forDifficulty(1);
      final detector = GuardianBalanceDetector(config: config, baseline: baseline);

      GuardianBalanceSnapshot? snap;
      for (int i = 0; i <= 1505; i++) {
        snap = detector.addSample(
          AccelerometerSample(timestampNs: i * stepNs, x: 0, y: 9.81, z: 0),
        );
        if (snap.isComplete) break;
      }

      expect(snap, isNotNull);
      expect(snap!.isComplete, isTrue);
      expect(snap.score, greaterThanOrEqualTo(900));
      expect(snap.stabilityPercent, greaterThan(98));
      expect(snap.flaggedCheatCount, 0);
      expect(detector.checkpoints.length, greaterThanOrEqualTo(29));
      expect(
        GamificationEngine.computeStars(
          score: snap.score,
          targetScore: config.targetScore,
          isValid: true,
        ),
        3,
      );
    });

    test('tilting beyond safe angle moves orb out of safe zone', () {
      final config = GuardianBalanceConfig.forDifficulty(1); // safeTiltDeg = 14°
      final detector = GuardianBalanceDetector(config: config, baseline: baseline);

      // 30° tilt around Z
      const rad = 30.0 * math.pi / 180.0;
      final tx = 9.81 * math.sin(rad);
      final ty = 9.81 * math.cos(rad);

      GuardianBalanceSnapshot? snap;
      for (int i = 0; i <= 150; i++) {
        snap = detector.addSample(
          AccelerometerSample(timestampNs: i * stepNs, x: tx, y: ty, z: 0),
        );
      }

      expect(snap!.tiltDeg, greaterThan(20));
      expect(snap.isInSafeZone, isFalse);
    });

    test('single shake applies penalty only — run remains valid', () {
      final config = GuardianBalanceConfig.forDifficulty(1);
      final detector = GuardianBalanceDetector(config: config, baseline: baseline);

      GuardianBalanceSnapshot? shakeSnap;
      GuardianBalanceSnapshot? finalSnap;
      for (int i = 0; i <= 1505; i++) {
        final isShake = i == 250; // 5 s in
        final snap = detector.addSample(
          AccelerometerSample(
            timestampNs: i * stepNs,
            x: isShake ? 18.0 : 0.0,
            y: 9.81,
            z: 0.0,
          ),
        );
        if (isShake) shakeSnap = snap;
        finalSnap = snap;
        if (snap.isComplete) break;
      }

      expect(shakeSnap!.event, GuardianBalanceEvent.shakePenalty);
      expect(shakeSnap.multiplier, 1.0);
      expect(finalSnap!.flaggedCheatCount, 1);

      final invalidReason = GamificationEngine.evaluateInvalidReason(
        durationMs: finalSnap.elapsedMs,
        expectedDurationMs: config.roundDurationMs,
        flaggedCheatCount: finalSnap.flaggedCheatCount,
        cheatDurationMs: finalSnap.cheatDurationMs,
      );
      expect(invalidReason, SessionInvalidReason.none);
    });

    test('five distinct shakes invalidate the whole run', () {
      final config = GuardianBalanceConfig.forDifficulty(1);
      final detector = GuardianBalanceDetector(config: config, baseline: baseline);

      final shakeTicks = {100, 200, 300, 400, 500}; // 2 s apart (> cooldown)
      GuardianBalanceSnapshot? finalSnap;
      for (int i = 0; i <= 1505; i++) {
        final isShake = shakeTicks.contains(i);
        finalSnap = detector.addSample(
          AccelerometerSample(
            timestampNs: i * stepNs,
            x: isShake ? 20.0 : 0.0,
            y: 9.81,
            z: 0.0,
          ),
        );
        if (finalSnap.isComplete) break;
      }

      expect(finalSnap!.flaggedCheatCount, 5);
      final invalidReason = GamificationEngine.evaluateInvalidReason(
        durationMs: finalSnap.elapsedMs,
        expectedDurationMs: config.roundDurationMs,
        flaggedCheatCount: finalSnap.flaggedCheatCount,
        cheatDurationMs: finalSnap.cheatDurationMs,
      );
      expect(invalidReason, SessionInvalidReason.tooManyShakes);
    });
  });
}
