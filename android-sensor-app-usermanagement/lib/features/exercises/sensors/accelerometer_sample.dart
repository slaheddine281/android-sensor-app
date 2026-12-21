import 'dart:math' as math;

/// Échantillon brut de l'accéléromètre matériel (`TYPE_ACCELEROMETER`).
///
/// [timestampNs] provient de `SensorEvent.timestamp` (horloge monotone Android
/// en nanosecondes). Les composantes [x], [y], [z] sont en m/s².
class AccelerometerSample {
  final int timestampNs;
  final double x;
  final double y;
  final double z;

  const AccelerometerSample({
    required this.timestampNs,
    required this.x,
    required this.y,
    required this.z,
  });

  double get timestampMs => timestampNs / 1e6;
}

/// Vecteur 3D léger sans dépendance externe.
class Vec3 {
  final double x;
  final double y;
  final double z;

  const Vec3(this.x, this.y, this.z);

  static const Vec3 zero = Vec3(0, 0, 0);

  double get magnitudeSquared => x * x + y * y + z * z;

  double get magnitude => math.sqrt(magnitudeSquared);

  Vec3 get normalized {
    final mag = magnitude;
    if (mag < 1e-9) return Vec3.zero;
    return Vec3(x / mag, y / mag, z / mag);
  }

  Vec3 operator +(Vec3 other) => Vec3(x + other.x, y + other.y, z + other.z);

  Vec3 operator -(Vec3 other) => Vec3(x - other.x, y - other.y, z - other.z);

  Vec3 operator *(double scalar) => Vec3(x * scalar, y * scalar, z * scalar);

  double dot(Vec3 other) => x * other.x + y * other.y + z * other.z;
}
