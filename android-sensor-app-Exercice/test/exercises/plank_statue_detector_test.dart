import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:stepquest/features/exercises/detectors/plank_statue_detector.dart';
import 'package:stepquest/features/exercises/gamification/gamification_engine.dart';
import 'package:stepquest/features/exercises/models/exercise_badge.dart';
import 'package:stepquest/features/exercises/models/exercise_progress.dart';
import 'package:stepquest/features/exercises/models/exercise_session.dart';
import 'package:stepquest/features/exercises/models/exercise_type.dart';
import 'package:stepquest/features/exercises/sensors/accelerometer_sample.dart';
import 'package:stepquest/features/exercises/sensors/calibration_collector.dart';

void main() {
  // Téléphone à plat sur le sol / entre avant-bras : gravité vers +Z
  const baseline = CalibrationBaseline(
    neutralGravity: Vec3(0, 0, 9.81),
    neutralGravityUnit: Vec3(0, 0, 1),
    noiseFloor: 0.15,
    sampleCount: 100,
  );
  const stepNs = 20000000; // 50 Hz

  group('PlankStatueDetector', () {
    test('steady plank earns 3 stars and 1 Hz ghost checkpoints', () {
      final detector = PlankStatueDetector(difficulty: 1, baseline: baseline);

      PlankStatueSnapshot? snap;
      for (int i = 0; i <= 1505; i++) {
        // Léger tremblement isométrique naturel (±0.35 m/s²)
        final tremor = 0.35 * math.sin(i * 0.4);
        snap = detector.addSample(
          AccelerometerSample(
            timestampNs: i * stepNs,
            x: tremor,
            y: 0.0,
            z: 9.81,
          ),
        );
        if (snap.isComplete) break;
      }

      expect(snap!.isComplete, isTrue);
      expect(snap.score, greaterThanOrEqualTo(900));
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

    test('tilting beyond tolerance leaves safe zone', () {
      final detector = PlankStatueDetector(difficulty: 1, baseline: baseline);
      const rad = 28.0 * math.pi / 180.0;
      PlankStatueSnapshot? snap;
      for (int i = 0; i <= 120; i++) {
        snap = detector.addSample(
          AccelerometerSample(
            timestampNs: i * stepNs,
            x: 9.81 * math.sin(rad),
            y: 0.0,
            z: 9.81 * math.cos(rad),
          ),
        );
      }
      expect(snap!.isInSafeZone, isFalse);
      expect(snap.tiltDeg, greaterThan(18));
    });

    test('single shake applies penalty only; unlocks ironCore badge at 3 stars', () {
      final detector = PlankStatueDetector(difficulty: 1, baseline: baseline);
      PlankStatueSnapshot? shakeSnap;
      PlankStatueSnapshot? finalSnap;
      for (int i = 0; i <= 1505; i++) {
        final isShake = i == 250;
        final snap = detector.addSample(
          AccelerometerSample(
            timestampNs: i * stepNs,
            x: isShake ? 18.0 : 0.0,
            y: 0.0,
            z: 9.81,
          ),
        );
        if (isShake) shakeSnap = snap;
        finalSnap = snap;
        if (snap.isComplete) break;
      }

      expect(shakeSnap!.event, PlankStatueEvent.shakePenalty);
      expect(finalSnap!.flaggedCheatCount, 1);
      expect(
        GamificationEngine.evaluateInvalidReason(
          durationMs: finalSnap.elapsedMs,
          expectedDurationMs: detector.config.roundDurationMs,
          flaggedCheatCount: finalSnap.flaggedCheatCount,
          cheatDurationMs: finalSnap.cheatDurationMs,
        ),
        SessionInvalidReason.none,
      );

      final session = ExerciseSession(
        id: GamificationEngine.generateUuidV4(),
        userId: 'u1',
        type: ExerciseType.plankStatue,
        difficulty: 1,
        startedAt: DateTime(2026, 12, 21),
        sessionLocalDate: '2026-12-21',
        durationMs: 30000,
        score: finalSnap.score,
        primaryMetric: finalSnap.holdPercent,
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
