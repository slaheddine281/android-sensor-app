import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:stepquest/features/exercises/detectors/sit_up_rocket_detector.dart';
import 'package:stepquest/features/exercises/gamification/gamification_engine.dart';
import 'package:stepquest/features/exercises/models/exercise_badge.dart';
import 'package:stepquest/features/exercises/models/exercise_progress.dart';
import 'package:stepquest/features/exercises/models/exercise_session.dart';
import 'package:stepquest/features/exercises/models/exercise_type.dart';
import 'package:stepquest/features/exercises/sensors/accelerometer_sample.dart';
import 'package:stepquest/features/exercises/sensors/calibration_collector.dart';

void main() {
  // Allongé sur le dos : téléphone plat sur la poitrine, gravité vers +Z
  const baseline = CalibrationBaseline(
    neutralGravity: Vec3(0, 0, 9.81),
    neutralGravityUnit: Vec3(0, 0, 1),
    noiseFloor: 0.15,
    sampleCount: 100,
  );
  const stepNs = 20000000; // 50 Hz

  int feedPitchAngle(
    SitUpRocketDetector detector,
    int startTick,
    double deg,
    int ticks,
  ) {
    final rad = deg * math.pi / 180.0;
    final gy = 9.81 * math.sin(rad);
    final gz = 9.81 * math.cos(rad);
    for (int i = 0; i < ticks; i++) {
      detector.addSample(
        AccelerometerSample(
          timestampNs: (startTick + i) * stepNs,
          x: 0.0,
          y: gy,
          z: gz,
        ),
      );
    }
    return startTick + ticks;
  }

  group('SitUpRocketDetector', () {
    test('counts tolerant sit-up reps (~32° chest tilt) with hysteresis', () {
      final config = SitUpRocketConfig.forDifficulty(1); // target 6, up 24°
      final detector = SitUpRocketDetector(config: config, baseline: baseline);

      int tick = 0;
      tick = feedPitchAngle(detector, tick, 0, 25);

      for (int r = 0; r < 6; r++) {
        tick = feedPitchAngle(detector, tick, 34, 40); // 0.8 s up
        tick = feedPitchAngle(detector, tick, 0, 40); // 0.8 s down
      }

      expect(detector.lastSnapshot!.reps, 6);
      expect(detector.lastSnapshot!.score, 6 * config.pointsPerRep);
      expect(detector.flaggedCheatCount, 0);
    });

    test('rejects sideways roll instead of proper sit-up pitch', () {
      final config = SitUpRocketConfig.forDifficulty(1);
      final detector = SitUpRocketDetector(config: config, baseline: baseline);

      int tick = 0;
      tick = feedPitchAngle(detector, tick, 0, 20);

      // Bascule le téléphone sur le côté (autour de l'axe Y -> gravité sur X)
      const rad = 45.0 * math.pi / 180.0;
      for (int i = 0; i < 45; i++) {
        detector.addSample(
          AccelerometerSample(
            timestampNs: (tick + i) * stepNs,
            x: 9.81 * math.sin(rad),
            y: 0.0,
            z: 9.81 * math.cos(rad),
          ),
        );
      }
      tick += 45;
      feedPitchAngle(detector, tick, 0, 45);

      expect(detector.lastSnapshot!.reps, 0);
      expect(detector.flaggedCheatCount, 1);
    });

    test('penalizes violent shake spike without counting a rep', () {
      final config = SitUpRocketConfig.forDifficulty(1);
      final detector = SitUpRocketDetector(config: config, baseline: baseline);

      feedPitchAngle(detector, 0, 0, 20);
      final snap = detector.addSample(
        const AccelerometerSample(
          timestampNs: 20 * stepNs,
          x: 0.0,
          y: 22.0,
          z: 9.81,
        ),
      );
      expect(snap.event, SitUpRocketEvent.shakeRejected);
      expect(snap.reps, 0);
      expect(snap.flaggedCheatCount, 1);
    });

    test('unlocks sitUpPilot badge at 3 stars and activates Daily Mix', () {
      expect(ExerciseType.implemented.length, greaterThanOrEqualTo(3));
      final mix = GamificationEngine.pickDailyMix(
        userId: 'u1',
        localDateKey: '2026-12-21',
        pool: ExerciseType.implemented,
      );
      expect(mix.length, 3);
      expect(mix.toSet().length, 3);

      final session = ExerciseSession(
        id: GamificationEngine.generateUuidV4(),
        userId: 'u1',
        type: ExerciseType.sitUpRocket,
        difficulty: 1,
        startedAt: DateTime(2026, 12, 21),
        sessionLocalDate: '2026-12-21',
        durationMs: 45000,
        score: 600,
        primaryMetric: 6,
        stars: 3,
        xpEarned: 130,
      );
      final progress = ExerciseProgress(
        userId: 'u1',
        totalXp: 130,
        level: 2,
        totalSessions: 1,
      );
      final badges = GamificationEngine.evaluateNewBadges(
        progress: progress,
        session: session,
      );
      expect(badges, contains(ExerciseBadgeCatalog.sitUpPilot));
    });
  });
}
