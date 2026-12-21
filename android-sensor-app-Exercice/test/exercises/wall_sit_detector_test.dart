import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:stepquest/features/exercises/detectors/wall_sit_detector.dart';
import 'package:stepquest/features/exercises/gamification/gamification_engine.dart';
import 'package:stepquest/features/exercises/models/exercise_badge.dart';
import 'package:stepquest/features/exercises/models/exercise_progress.dart';
import 'package:stepquest/features/exercises/models/exercise_session.dart';
import 'package:stepquest/features/exercises/models/exercise_type.dart';
import 'package:stepquest/features/exercises/sensors/accelerometer_sample.dart';
import 'package:stepquest/features/exercises/sensors/calibration_collector.dart';

void main() {
  // Téléphone à plat sur la cuisse : gravité vers +Z
  const baseline = CalibrationBaseline(
    neutralGravity: Vec3(0, 0, 9.81),
    neutralGravityUnit: Vec3(0, 0, 1),
    noiseFloor: 0.15,
    sampleCount: 100,
  );
  const stepNs = 20000000; // 50 Hz

  group('WallSitDetector', () {
    test('steady wall sit completes with 3 stars and rising chargeRatio', () {
      final detector = WallSitDetector(difficulty: 1, baseline: baseline);

      WallSitSnapshot? snap;
      for (int i = 0; i <= 1505; i++) {
        // Léger tremblement des quadriceps toléré (±0.4 m/s²)
        final legTremor = 0.4 * math.sin(i * 0.5);
        snap = detector.addSample(
          AccelerometerSample(
            timestampNs: i * stepNs,
            x: 0.0,
            y: legTremor,
            z: 9.81,
          ),
        );
        if (snap.isComplete) break;
      }

      expect(snap!.isComplete, isTrue);
      expect(snap.chargeRatio, greaterThanOrEqualTo(0.9));
      expect(snap.holdPercent, greaterThan(98));
      expect(snap.flaggedCheatCount, 0);
      expect(detector.checkpoints.length, greaterThanOrEqualTo(29));
      expect(
        GamificationEngine.computeStars(
          score: snap.score,
          targetScore: detector.config.targetScore,
          isValid: true,
        ),
        3,
      );
    });

    test('stand-up tilt (>25°) moves bubble out of safe zone', () {
      final detector = WallSitDetector(difficulty: 1, baseline: baseline);
      const rad = 30.0 * math.pi / 180.0;
      WallSitSnapshot? snap;
      for (int i = 0; i <= 120; i++) {
        snap = detector.addSample(
          AccelerometerSample(
            timestampNs: i * stepNs,
            x: 0.0,
            y: 9.81 * math.sin(rad),
            z: 9.81 * math.cos(rad),
          ),
        );
      }
      expect(snap!.isInSafeZone, isFalse);
      expect(snap.tiltDeg, greaterThan(20));
    });

    test('five distinct shakes invalidate the run; 3 stars unlocks ironCore', () {
      final detector = WallSitDetector(difficulty: 1, baseline: baseline);
      final shakeTicks = {100, 200, 300, 400, 500};
      WallSitSnapshot? finalSnap;
      for (int i = 0; i <= 1505; i++) {
        finalSnap = detector.addSample(
          AccelerometerSample(
            timestampNs: i * stepNs,
            x: shakeTicks.contains(i) ? 19.0 : 0.0,
            y: 0.0,
            z: 9.81,
          ),
        );
        if (finalSnap.isComplete) break;
      }

      expect(finalSnap!.flaggedCheatCount, 5);
      expect(
        GamificationEngine.evaluateInvalidReason(
          durationMs: finalSnap.elapsedMs,
          expectedDurationMs: detector.config.roundDurationMs,
          flaggedCheatCount: finalSnap.flaggedCheatCount,
          cheatDurationMs: finalSnap.cheatDurationMs,
        ),
        SessionInvalidReason.tooManyShakes,
      );

      final session = ExerciseSession(
        id: GamificationEngine.generateUuidV4(),
        userId: 'u1',
        type: ExerciseType.wallSit,
        difficulty: 1,
        startedAt: DateTime(2026, 12, 21),
        sessionLocalDate: '2026-12-21',
        durationMs: 30000,
        score: 960,
        primaryMetric: 98,
        stars: 3,
        xpEarned: 130,
      );
      final badges = GamificationEngine.evaluateNewBadges(
        progress: const ExerciseProgress(userId: 'u1', totalSessions: 1),
        session: session,
      );
      expect(badges, contains(ExerciseBadgeCatalog.ironCore));
    });
  });
}
