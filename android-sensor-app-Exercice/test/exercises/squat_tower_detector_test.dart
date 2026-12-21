import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:stepquest/features/exercises/detectors/squat_tower_detector.dart';
import 'package:stepquest/features/exercises/sensors/accelerometer_sample.dart';
import 'package:stepquest/features/exercises/sensors/calibration_collector.dart';

void main() {
  const baseline = CalibrationBaseline.fallbackPortrait;
  const stepNs = 20000000; // 50 Hz (20 ms)

  void feedQuiet(
    SquatTowerDetector detector,
    int startTick,
    int count, {
    void Function(SquatTowerSnapshot snap)? onSnap,
  }) {
    for (int i = 0; i < count; i++) {
      final snap = detector.addSample(
        AccelerometerSample(
          timestampNs: (startTick + i) * stepNs,
          x: 0.0,
          y: 9.81,
          z: 0.0,
        ),
      );
      onSnap?.call(snap);
    }
  }

  /// Injecte un cycle réaliste de squat poitrine (faible amplitude verticale).
  int feedSquat(
    SquatTowerDetector detector,
    int startTick, {
    double amplitude = 1.4, // volontairement modeste pour tester la tolérance
    int durationTicks = 80, // 1,6 s
    void Function(SquatTowerSnapshot snap)? onSnap,
  }) {
    for (int i = 0; i < durationTicks; i++) {
      final phase = (i / durationTicks) * 2.0 * math.pi;
      // Négatif en descente, positif en remontée
      final dy = -amplitude * math.sin(phase);
      final snap = detector.addSample(
        AccelerometerSample(
          timestampNs: (startTick + i) * stepNs,
          x: 0.0,
          y: 9.81 + dy,
          z: 0.0,
        ),
      );
      onSnap?.call(snap);
    }
    return startTick + durationTicks;
  }

  group('SquatTowerDetector', () {
    test('detects gentle chest-held squats (small amplitude ~1.2 m/s²)', () {
      final config = SquatTowerConfig.forDifficulty(1);
      final detector = SquatTowerDetector(config: config, baseline: baseline);

      int tick = 0;
      feedQuiet(detector, tick, 25);
      tick += 25;

      for (int r = 0; r < 5; r++) {
        tick = feedSquat(detector, tick, amplitude: 1.25, durationTicks: 80);
        feedQuiet(detector, tick, 35); // 0.7 s pause
        tick += 35;
      }

      expect(detector.lastSnapshot!.floors, 5);
      expect(detector.lastSnapshot!.score, greaterThanOrEqualTo(250));
      expect(detector.flaggedCheatCount, 0);
    });

    test('awards golden bonus floor for steady tempo', () {
      final config = SquatTowerConfig.forDifficulty(1);
      final detector = SquatTowerDetector(config: config, baseline: baseline);

      int tick = 0;
      feedQuiet(detector, tick, 20);
      tick += 20;

      // 4 squats à intervalle très régulier (~2.2 s chacun)
      for (int r = 0; r < 4; r++) {
        tick = feedSquat(detector, tick, amplitude: 1.6, durationTicks: 75);
        feedQuiet(detector, tick, 35);
        tick += 35;
      }

      final snap = detector.lastSnapshot!;
      expect(snap.floors, 4);
      expect(snap.bonusFloors, greaterThanOrEqualTo(1));
      expect(snap.score, greaterThan(4 * config.pointsPerFloor));
    });

    test('rejects violent shake spike and counts penalty', () {
      final config = SquatTowerConfig.forDifficulty(1);
      final detector = SquatTowerDetector(config: config, baseline: baseline);

      feedQuiet(detector, 0, 20);
      final shakeSnap = detector.addSample(
        const AccelerometerSample(
          timestampNs: 20 * stepNs,
          x: 24.0,
          y: 9.81,
          z: 0.0,
        ),
      );

      expect(shakeSnap.event, SquatTowerEvent.shakeRejected);
      expect(shakeSnap.floors, 0);
      expect(shakeSnap.flaggedCheatCount, 1);
    });

    test('ignores pure sideways lateral shaking (anti-cheat)', () {
      final config = SquatTowerConfig.forDifficulty(1);
      final detector = SquatTowerDetector(config: config, baseline: baseline);

      int tick = 0;
      feedQuiet(detector, tick, 20);
      tick += 20;

      // Faible composante verticale mais forte secousse latérale
      for (int i = 0; i < 80; i++) {
        final phase = (i / 80) * 2.0 * math.pi;
        detector.addSample(
          AccelerometerSample(
            timestampNs: (tick + i) * stepNs,
            x: 5.5 * math.sin(phase * 3),
            y: 9.81 - 1.3 * math.sin(phase),
            z: 0.0,
          ),
        );
      }
      tick += 80;
      feedQuiet(detector, tick, 40);

      expect(detector.lastSnapshot!.floors, 0);
      expect(detector.flaggedCheatCount, greaterThanOrEqualTo(1));
    });

    test('completes round at 45s with 1 Hz ghost checkpoints', () {
      final config = SquatTowerConfig.forDifficulty(1);
      final detector = SquatTowerDetector(config: config, baseline: baseline);

      int tick = 0;
      while (tick <= 2260) {
        final snap = detector.addSample(
          AccelerometerSample(
            timestampNs: tick * stepNs,
            x: 0.0,
            y: 9.81,
            z: 0.0,
          ),
        );
        if (snap.isComplete) break;
        tick++;
      }

      expect(detector.isComplete, isTrue);
      expect(detector.checkpoints.length, greaterThanOrEqualTo(44));
    });
  });
}
