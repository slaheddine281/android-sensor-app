import 'package:flutter_test/flutter_test.dart';
import 'package:stepquest/features/exercises/sensors/accelerometer_sample.dart';
import 'package:stepquest/features/exercises/sensors/calibration_collector.dart';
import 'package:stepquest/features/exercises/sensors/gravity_filter.dart';

void main() {
  group('GravityFilter', () {
    test('separates constant gravity from linear spike', () {
      final filter = GravityFilter(tauSeconds: 0.25);

      // Stabilize on portrait gravity (0, 9.81, 0) at 50 Hz
      FilteredAccel last = filter.update(
        const AccelerometerSample(timestampNs: 0, x: 0, y: 9.81, z: 0),
      );
      expect(last.linear.magnitude, closeTo(0.0, 1e-6));

      for (int i = 1; i <= 50; i++) {
        last = filter.update(
          AccelerometerSample(
            timestampNs: i * 20000000, // 20 ms
            x: 0,
            y: 9.81,
            z: 0,
          ),
        );
      }
      expect(last.gravity.y, closeTo(9.81, 0.01));
      expect(last.linear.magnitude, closeTo(0.0, 0.01));

      // Inject a sudden upward spike of +8 m/s²
      final spike = filter.update(
        const AccelerometerSample(
          timestampNs: 51 * 20000000,
          x: 0,
          y: 17.81,
          z: 0,
        ),
      );
      expect(spike.linear.y, greaterThan(6.5));
      expect(spike.gravity.y, lessThan(11.0));
    });

    test('adapts smoothly to different sampling intervals', () {
      final fast = GravityFilter(tauSeconds: 0.25);
      final slow = GravityFilter(tauSeconds: 0.25);

      fast.update(const AccelerometerSample(timestampNs: 0, x: 0, y: 9.81, z: 0));
      slow.update(const AccelerometerSample(timestampNs: 0, x: 0, y: 9.81, z: 0));

      // Step to a tilted gravity vector over 1.0 s total
      FilteredAccel fastOut = fast.update(
        const AccelerometerSample(timestampNs: 10000000, x: 5, y: 8.44, z: 0),
      );
      for (int i = 2; i <= 100; i++) {
        fastOut = fast.update(
          AccelerometerSample(timestampNs: i * 10000000, x: 5, y: 8.44, z: 0),
        );
      }

      FilteredAccel slowOut = slow.update(
        const AccelerometerSample(timestampNs: 50000000, x: 5, y: 8.44, z: 0),
      );
      for (int i = 2; i <= 20; i++) {
        slowOut = slow.update(
          AccelerometerSample(timestampNs: i * 50000000, x: 5, y: 8.44, z: 0),
        );
      }

      // Both 100 Hz and 20 Hz should converge similarly after 1 s
      expect((fastOut.gravity.x - slowOut.gravity.x).abs(), lessThan(0.25));
      expect((fastOut.gravity.y - slowOut.gravity.y).abs(), lessThan(0.25));
    });
  });

  group('CalibrationCollector', () {
    test('completes after durationMs and estimates neutral gravity + noise', () {
      final collector = CalibrationCollector(durationMs: 2000);
      CalibrationBaseline? result;

      for (int i = 0; i <= 105; i++) {
        result = collector.addSample(
          AccelerometerSample(
            timestampNs: i * 20000000, // 20 ms
            x: (i.isEven ? 0.1 : -0.1),
            y: 9.81,
            z: 0.0,
          ),
        );
        if (result != null) break;
      }

      expect(result, isNotNull);
      expect(result!.neutralGravityUnit.y, closeTo(1.0, 0.02));
      expect(result.sampleCount, greaterThanOrEqualTo(50));
      expect(result.noiseFloor, greaterThanOrEqualTo(0.05));
      expect(collector.isComplete, isTrue);
    });
  });
}
