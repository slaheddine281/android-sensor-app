import 'accelerometer_sample.dart';

/// Résultat du filtrage passe-bas sur un échantillon d'accéléromètre.
class FilteredAccel {
  final int timestampNs;
  final double dtSeconds;
  final Vec3 raw;
  final Vec3 gravity;
  final Vec3 linear;

  const FilteredAccel({
    required this.timestampNs,
    required this.dtSeconds,
    required this.raw,
    required this.gravity,
    required this.linear,
  });
}

/// Filtre passe-bas adaptatif basé sur les timestamps matériels (`dt`).
///
/// Contrairement à un facteur `alpha` fixe (qui varie selon la fréquence
/// d'échantillonnage du téléphone), `alpha = tau / (tau + dt)` garantit la
/// même fréquence de coupure sur tous les appareils Android (50 Hz à 200 Hz).
class GravityFilter {
  final double tauSeconds;

  bool _initialized = false;
  int _lastTimestampNs = 0;
  Vec3 _gravity = Vec3.zero;

  GravityFilter({this.tauSeconds = 0.25});

  bool get isInitialized => _initialized;
  Vec3 get gravity => _gravity;

  void reset() {
    _initialized = false;
    _lastTimestampNs = 0;
    _gravity = Vec3.zero;
  }

  FilteredAccel update(AccelerometerSample sample) {
    final raw = Vec3(sample.x, sample.y, sample.z);

    if (!_initialized) {
      _initialized = true;
      _lastTimestampNs = sample.timestampNs;
      _gravity = raw;
      return FilteredAccel(
        timestampNs: sample.timestampNs,
        dtSeconds: 0.0,
        raw: raw,
        gravity: _gravity,
        linear: Vec3.zero,
      );
    }

    final rawDtNs = sample.timestampNs - _lastTimestampNs;
    // Protège contre un timestamp hors ordre ou un long saut après reprise
    final dtSeconds = rawDtNs <= 0
        ? 0.02
        : (rawDtNs / 1e9).clamp(0.001, 0.25);
    _lastTimestampNs = sample.timestampNs;

    final alpha = tauSeconds / (tauSeconds + dtSeconds);
    _gravity = Vec3(
      alpha * _gravity.x + (1.0 - alpha) * raw.x,
      alpha * _gravity.y + (1.0 - alpha) * raw.y,
      alpha * _gravity.z + (1.0 - alpha) * raw.z,
    );

    final linear = raw - _gravity;

    return FilteredAccel(
      timestampNs: sample.timestampNs,
      dtSeconds: dtSeconds,
      raw: raw,
      gravity: _gravity,
      linear: linear,
    );
  }
}
