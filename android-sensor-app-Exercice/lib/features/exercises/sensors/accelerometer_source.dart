import 'accelerometer_sample.dart';

enum SensorSamplingRate { fastest, game, ui, normal }

/// Interface abstraite de lecture de l'accéléromètre.
/// Permet d'injecter des données synthétiques dans les tests unitaires
/// ou de brancher un autre fournisseur (ex. `sensors_plus` sur iOS) plus tard.
abstract class AccelerometerSource {
  Future<bool> hasAccelerometer();

  Stream<AccelerometerSample> stream({
    SensorSamplingRate rate = SensorSamplingRate.game,
  });

  Future<void> setKeepScreenOn(bool enabled);
}
