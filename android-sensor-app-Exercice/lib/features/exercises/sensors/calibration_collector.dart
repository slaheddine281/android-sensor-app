import 'dart:math' as math;
import 'accelerometer_sample.dart';
import 'gravity_filter.dart';

/// Résultat d'une courte calibration (gravité neutre + bruit de fond).
class CalibrationBaseline {
  final Vec3 neutralGravity;
  final Vec3 neutralGravityUnit;
  final double noiseFloor; // moyenne de |linear| au repos (m/s²)
  final int sampleCount;

  const CalibrationBaseline({
    required this.neutralGravity,
    required this.neutralGravityUnit,
    required this.noiseFloor,
    required this.sampleCount,
  });

  /// Calibration par défaut (portrait standard) si aucun échantillon n'est reçu.
  static const CalibrationBaseline fallbackPortrait = CalibrationBaseline(
    neutralGravity: Vec3(0, 9.81, 0),
    neutralGravityUnit: Vec3(0, 1, 0),
    noiseFloor: 0.15,
    sampleCount: 0,
  );
}

/// Collecte les échantillons pendant [durationMs] pour établir la référence neutre.
class CalibrationCollector {
  final int durationMs;
  final GravityFilter _filter = GravityFilter(tauSeconds: 0.2);

  int? _startTimestampNs;
  int _lastTimestampNs = 0;
  double _sumGx = 0;
  double _sumGy = 0;
  double _sumGz = 0;
  double _sumNoise = 0;
  int _count = 0;
  bool _isComplete = false;
  CalibrationBaseline? _result;

  CalibrationCollector({this.durationMs = 2000});

  bool get isComplete => _isComplete;
  CalibrationBaseline? get result => _result;

  double get progress {
    final start = _startTimestampNs;
    if (start == null) return 0;
    if (_isComplete) return 1;
    final elapsedMs = (_lastTimestampNs - start) / 1e6;
    return (elapsedMs / durationMs).clamp(0.0, 1.0);
  }

  void reset() {
    _filter.reset();
    _startTimestampNs = null;
    _lastTimestampNs = 0;
    _sumGx = 0;
    _sumGy = 0;
    _sumGz = 0;
    _sumNoise = 0;
    _count = 0;
    _isComplete = false;
    _result = null;
  }

  /// Retourne la [CalibrationBaseline] dès que la durée est écoulée, sinon `null`.
  CalibrationBaseline? addSample(AccelerometerSample sample) {
    if (_isComplete) return _result;

    _startTimestampNs ??= sample.timestampNs;
    _lastTimestampNs = sample.timestampNs;

    final filtered = _filter.update(sample);
    _sumGx += filtered.raw.x;
    _sumGy += filtered.raw.y;
    _sumGz += filtered.raw.z;
    _sumNoise += filtered.linear.magnitude;
    _count++;

    final elapsedMs = (sample.timestampNs - _startTimestampNs!) / 1e6;
    if (elapsedMs >= durationMs && _count >= 5) {
      final meanG = Vec3(_sumGx / _count, _sumGy / _count, _sumGz / _count);
      final gMag = math.sqrt(meanG.magnitudeSquared);
      final unit = gMag > 1e-6 ? meanG * (1.0 / gMag) : const Vec3(0, 1, 0);
      _result = CalibrationBaseline(
        neutralGravity: meanG,
        neutralGravityUnit: unit,
        noiseFloor: (_sumNoise / _count).clamp(0.05, 1.0),
        sampleCount: _count,
      );
      _isComplete = true;
      return _result;
    }
    return null;
  }
}
