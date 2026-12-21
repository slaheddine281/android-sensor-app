/// Fichier unique de réglage des seuils pour le Batch A :
/// - Sit-up Rocket (abdos par inclinaison poitrine)
/// - Plank Statue (gainage immobile)
/// - Wall Sit (chaise contre le mur immobile)
///
/// Tous les seuils sont volontairement tolérants pour les téléphones tenus
/// à la main ou posés sur le corps. Modifie ces valeurs pour affiner la
/// sensibilité sans toucher à la logique des détecteurs.
library;

class SitUpRocketThresholds {
  SitUpRocketThresholds._();

  static const int roundDurationMs = 45000;
  static const int pointsPerRep = 100;

  /// Objectif de répétitions par niveau (1 à 5).
  static const List<int> targetRepsByDifficulty = [6, 8, 10, 12, 15];

  /// Angle minimal d'inclinaison du buste (°) pour valider la montée.
  /// Tolérant : un crunch/sit-up poitrine produit souvent 24°–45°.
  static const List<double> upTiltDegByDifficulty = [24.0, 27.0, 30.0, 33.0, 36.0];

  /// Angle maximal (°) pour considérer le retour au sol (hystérésis).
  static const List<double> downReturnDegByDifficulty = [11.0, 12.0, 13.0, 14.0, 15.0];

  /// Inclinaison latérale max (°) tolérée (anti-cheat : évite de basculer le téléphone sur le côté).
  static const double maxSideRollDeg = 34.0;

  /// Intervalle minimal (ms) entre deux répétitions valides (timestamps matériels).
  static const int minRepIntervalMs = 1050;

  /// Intervalle sous lequel un cycle est considéré comme une secousse rapide.
  static const int fastCheatIntervalMs = 600;

  /// Pic linéaire (m/s²) déclenchant une pénalité de secousse.
  static const double maxSpikeMs2 = 16.0;

  /// Constante de temps (s) du filtre passe-bas gravité.
  static const double gravityTauSeconds = 0.25;

  /// Lissage (ms) appliqué à l'angle d'inclinaison.
  static const double tiltSmoothMs = 80.0;

  /// Durée de pénalité (ms) et cooldown anti-spam (ms) après secousse.
  static const int penaltyWindowMs = 800;
  static const int shakeCooldownMs = 1000;

  /// Durée (ms) de l'animation de poussée fusée après une rep valide.
  static const int boostFlashMs = 700;

  static int targetRepsFor(int difficulty) =>
      targetRepsByDifficulty[difficulty.clamp(1, 5) - 1];

  static double upTiltDegFor(int difficulty) =>
      upTiltDegByDifficulty[difficulty.clamp(1, 5) - 1];

  static double downReturnDegFor(int difficulty) =>
      downReturnDegByDifficulty[difficulty.clamp(1, 5) - 1];
}

class StaticHoldThresholds {
  final int roundDurationMs;
  final int targetScore;
  final double safeTiltDeg;
  final double tremorLimitMs2;
  final double perfectRadiusFactor;
  final double perfectTremorFactor;
  final double shakeThresholdMs2;
  final int penaltyWindowMs;
  final int shakeCooldownMs;
  final double gravityTauSeconds;
  final double baseRateFactor;
  final double multiplier2ThresholdMs;
  final double multiplier15ThresholdMs;

  const StaticHoldThresholds({
    required this.roundDurationMs,
    this.targetScore = 1000,
    required this.safeTiltDeg,
    required this.tremorLimitMs2,
    this.perfectRadiusFactor = 0.48,
    this.perfectTremorFactor = 0.55,
    this.shakeThresholdMs2 = 12.5,
    this.penaltyWindowMs = 900,
    this.shakeCooldownMs = 1000,
    this.gravityTauSeconds = 0.25,
    this.baseRateFactor = 0.85,
    this.multiplier15ThresholdMs = 2000,
    this.multiplier2ThresholdMs = 4500,
  });
}

class PlankStatueThresholds {
  PlankStatueThresholds._();

  static const List<int> roundDurationMsByDifficulty = [
    30000,
    35000,
    40000,
    45000,
    50000,
  ];
  static const List<double> safeTiltDegByDifficulty = [
    15.0,
    13.0,
    11.0,
    9.0,
    7.5,
  ];
  static const List<double> tremorLimitMs2ByDifficulty = [
    2.8,
    2.4,
    2.1,
    1.8,
    1.5,
  ];

  static StaticHoldThresholds forDifficulty(int difficulty) {
    final i = difficulty.clamp(1, 5) - 1;
    return StaticHoldThresholds(
      roundDurationMs: roundDurationMsByDifficulty[i],
      safeTiltDeg: safeTiltDegByDifficulty[i],
      tremorLimitMs2: tremorLimitMs2ByDifficulty[i],
    );
  }
}

class WallSitThresholds {
  WallSitThresholds._();

  static const List<int> roundDurationMsByDifficulty = [
    30000,
    35000,
    40000,
    50000,
    60000,
  ];
  static const List<double> safeTiltDegByDifficulty = [
    16.0,
    14.0,
    12.0,
    10.0,
    8.0,
  ];
  static const List<double> tremorLimitMs2ByDifficulty = [
    2.6,
    2.2,
    1.9,
    1.65,
    1.4,
  ];

  static StaticHoldThresholds forDifficulty(int difficulty) {
    final i = difficulty.clamp(1, 5) - 1;
    return StaticHoldThresholds(
      roundDurationMs: roundDurationMsByDifficulty[i],
      safeTiltDeg: safeTiltDegByDifficulty[i],
      tremorLimitMs2: tremorLimitMs2ByDifficulty[i],
    );
  }
}
