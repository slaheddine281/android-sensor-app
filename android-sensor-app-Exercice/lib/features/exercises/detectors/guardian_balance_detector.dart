import 'dart:math' as math;
import '../models/ghost_run.dart';
import '../sensors/accelerometer_sample.dart';
import '../sensors/calibration_collector.dart';
import '../sensors/gravity_filter.dart';

/// Paramètres de difficulté pour Guardian Balance (niveaux 1 à 5).
class GuardianBalanceConfig {
  final int difficulty;
  final int roundDurationMs;
  final double safeTiltDeg;
  final double tremorLimitMs2;
  final double shakeThresholdMs2;
  final int shakeCooldownMs;
  final int penaltyWindowMs;
  final int targetScore;

  const GuardianBalanceConfig({
    required this.difficulty,
    required this.roundDurationMs,
    required this.safeTiltDeg,
    required this.tremorLimitMs2,
    this.shakeThresholdMs2 = 12.0,
    this.shakeCooldownMs = 1000,
    this.penaltyWindowMs = 900,
    this.targetScore = 1000,
  });

  factory GuardianBalanceConfig.forDifficulty(int difficulty) {
    switch (difficulty.clamp(1, 5)) {
      case 1:
        return const GuardianBalanceConfig(
          difficulty: 1,
          roundDurationMs: 30000,
          safeTiltDeg: 14.0,
          tremorLimitMs2: 2.5,
        );
      case 2:
        return const GuardianBalanceConfig(
          difficulty: 2,
          roundDurationMs: 30000,
          safeTiltDeg: 12.0,
          tremorLimitMs2: 2.2,
        );
      case 3:
        return const GuardianBalanceConfig(
          difficulty: 3,
          roundDurationMs: 35000,
          safeTiltDeg: 10.0,
          tremorLimitMs2: 1.9,
        );
      case 4:
        return const GuardianBalanceConfig(
          difficulty: 4,
          roundDurationMs: 40000,
          safeTiltDeg: 8.0,
          tremorLimitMs2: 1.65,
        );
      case 5:
      default:
        return const GuardianBalanceConfig(
          difficulty: 5,
          roundDurationMs: 45000,
          safeTiltDeg: 6.0,
          tremorLimitMs2: 1.4,
        );
    }
  }
}

enum GuardianBalanceEvent {
  none,
  enteredPerfectZone,
  leftSafeZone,
  shakePenalty,
  completed,
}

/// Instantané temps réel exposé au canvas UI.
class GuardianBalanceSnapshot {
  final int elapsedMs;
  final int remainingMs;
  final int score;
  final double orbX; // normalisé : 1.0 = bord du cercle sûr
  final double orbY; // normalisé : 1.0 = bord du cercle sûr
  final double tiltDeg;
  final double tremorMs2;
  final bool isInSafeZone;
  final bool isInPerfectZone;
  final double multiplier; // 1.0 / 1.5 / 2.0
  final double stabilityPercent; // 0..100
  final int flaggedCheatCount;
  final int cheatDurationMs;
  final bool isPenaltyActive;
  final bool isComplete;
  final GuardianBalanceEvent event;
  final String? feedbackMessage;

  const GuardianBalanceSnapshot({
    required this.elapsedMs,
    required this.remainingMs,
    required this.score,
    required this.orbX,
    required this.orbY,
    required this.tiltDeg,
    required this.tremorMs2,
    required this.isInSafeZone,
    required this.isInPerfectZone,
    required this.multiplier,
    required this.stabilityPercent,
    required this.flaggedCheatCount,
    required this.cheatDurationMs,
    required this.isPenaltyActive,
    required this.isComplete,
    required this.event,
    this.feedbackMessage,
  });
}

/// Détecteur pur Dart pour Guardian Balance.
/// Combine l'inclinaison (angle par rapport à la gravité calibrée) et les
/// micro-tremblements (`|accélération linéaire|`).
class GuardianBalanceDetector {
  final GuardianBalanceConfig config;
  final CalibrationBaseline baseline;
  final GravityFilter _filter = GravityFilter(tauSeconds: 0.25);

  late final Vec3 _axisRight;
  late final Vec3 _axisUp;

  int? _startTimestampNs;
  int _lastTimestampNs = 0;
  int _elapsedMs = 0;
  double _rawScore = 0;
  double _perfectStreakMs = 0;
  double _safeTimeMs = 0;
  double _multiplier = 1.0;

  bool _wasInSafe = true;
  bool _wasInPerfect = false;
  bool _isComplete = false;

  int _flaggedCheatCount = 0;
  int _cheatDurationMs = 0;
  int _lastShakeTimestampMs = -99999;
  int _penaltyRemainingMs = 0;

  int _nextCheckpointMs = 1000;
  final List<GhostPoint> _checkpoints = [];

  GuardianBalanceSnapshot? _lastSnapshot;

  GuardianBalanceDetector({
    required this.config,
    required this.baseline,
  }) {
    final gHat = baseline.neutralGravityUnit.magnitude > 1e-6
        ? baseline.neutralGravityUnit.normalized
        : const Vec3(0, 1, 0);

    // Construit une base locale orthonormée (right, up) perpendiculaire à gHat
    final refX = gHat.x.abs() < 0.85 ? const Vec3(1, 0, 0) : const Vec3(0, 0, 1);
    final projX = refX - gHat * refX.dot(gHat);
    _axisRight = projX.normalized;
    _axisUp = _cross(gHat, _axisRight).normalized;
  }

  List<GhostPoint> get checkpoints => List.unmodifiable(_checkpoints);
  int get flaggedCheatCount => _flaggedCheatCount;
  int get cheatDurationMs => _cheatDurationMs;
  bool get isComplete => _isComplete;
  GuardianBalanceSnapshot? get lastSnapshot => _lastSnapshot;

  static Vec3 _cross(Vec3 a, Vec3 b) => Vec3(
        a.y * b.z - a.z * b.y,
        a.z * b.x - a.x * b.z,
        a.x * b.y - a.y * b.x,
      );

  /// Recale l'horloge après une pause pour ne pas compter le temps en pause.
  void resetTimestampAnchor() {
    _lastTimestampNs = 0;
  }

  GuardianBalanceSnapshot addSample(AccelerometerSample sample) {
    if (_isComplete && _lastSnapshot != null) return _lastSnapshot!;

    final filtered = _filter.update(sample);

    double dtMs = 20.0;
    if (_startTimestampNs == null) {
      _startTimestampNs = sample.timestampNs;
      _lastTimestampNs = sample.timestampNs;
      dtMs = 0.0;
    } else if (_lastTimestampNs == 0) {
      // Reprise après pause
      _lastTimestampNs = sample.timestampNs;
      dtMs = 0.0;
    } else {
      final rawDtNs = sample.timestampNs - _lastTimestampNs;
      dtMs = rawDtNs <= 0 ? 0.0 : (rawDtNs / 1e6).clamp(0.0, 200.0);
      _lastTimestampNs = sample.timestampNs;
    }

    _elapsedMs = math.min(
      config.roundDurationMs,
      _elapsedMs + dtMs.round(),
    );

    // 1. Inclinaison (angle entre gravité filtrée et référence calibrée)
    final gHat = filtered.gravity.magnitude > 1e-6
        ? filtered.gravity.normalized
        : baseline.neutralGravityUnit;
    final cosAngle =
        gHat.dot(baseline.neutralGravityUnit).clamp(-1.0, 1.0);
    final tiltDeg = math.acos(cosAngle) * (180.0 / math.pi);

    // 2. Tremblements (accélération linéaire au-dessus du bruit de fond)
    final linearMag = filtered.linear.magnitude;
    final adjustedTremor =
        math.max(0.0, linearMag - baseline.noiseFloor * 0.6);

    // 3. Projection 2D de l'orbe dans la zone cible
    final sinSafe = math.sin(config.safeTiltDeg * math.pi / 180.0).clamp(0.05, 1.0);
    final tiltX = gHat.dot(_axisRight) / sinSafe;
    final tiltY = -gHat.dot(_axisUp) / sinSafe;

    // Ajoute une légère vibration proportionnelle au tremblement
    final tremorScale = 0.25 / config.tremorLimitMs2;
    final rawOrbX = tiltX + filtered.linear.dot(_axisRight) * tremorScale;
    final rawOrbY = tiltY - filtered.linear.dot(_axisUp) * tremorScale;
    final orbRadius = math.sqrt(rawOrbX * rawOrbX + rawOrbY * rawOrbY);
    final clampedRadius = orbRadius.clamp(0.0, 1.55);
    final scaleFactor = orbRadius > 1e-6 ? clampedRadius / orbRadius : 1.0;
    final orbX = rawOrbX * scaleFactor;
    final orbY = rawOrbY * scaleFactor;

    // 4. Anti-cheat : secousse brutale => pénalité uniquement (ne tue pas le run d'un coup)
    GuardianBalanceEvent event = GuardianBalanceEvent.none;
    String? feedback;

    final isShakeNow = linearMag > config.shakeThresholdMs2;
    if (isShakeNow &&
        (_elapsedMs - _lastShakeTimestampMs) >= config.shakeCooldownMs) {
      _flaggedCheatCount++;
      _lastShakeTimestampMs = _elapsedMs;
      _penaltyRemainingMs = config.penaltyWindowMs;
      _multiplier = 1.0;
      _perfectStreakMs = 0;
      event = GuardianBalanceEvent.shakePenalty;
      feedback = 'Reste calme, évite les secousses';
    }

    if (_penaltyRemainingMs > 0) {
      final consume = math.min(_penaltyRemainingMs, dtMs.round());
      _penaltyRemainingMs -= consume;
      _cheatDurationMs += consume;
    }

    final isPenaltyActive = _penaltyRemainingMs > 0;
    final isInSafeZone =
        !isPenaltyActive &&
        tiltDeg <= config.safeTiltDeg &&
        adjustedTremor <= config.tremorLimitMs2;
    final isInPerfectZone =
        isInSafeZone &&
        clampedRadius <= 0.42 &&
        adjustedTremor <= config.tremorLimitMs2 * 0.45;

    // 5. Scoring continu & multiplicateur de précision
    if (isInSafeZone) {
      _safeTimeMs += dtMs;
      if (isInPerfectZone) {
        _perfectStreakMs += dtMs;
        if (_perfectStreakMs >= 4500) {
          _multiplier = 2.0;
        } else if (_perfectStreakMs >= 2000) {
          _multiplier = 1.5;
        }
        if (!_wasInPerfect && event == GuardianBalanceEvent.none) {
          event = GuardianBalanceEvent.enteredPerfectZone;
          feedback = 'Parfait ! Reste au centre';
        }
      } else {
        _perfectStreakMs = math.max(0.0, _perfectStreakMs - dtMs * 0.5);
        if (_perfectStreakMs < 1500) {
          _multiplier = 1.0;
        }
      }

      // 80% de la cible si stable dans la zone sûre, 100% avec le multiplicateur
      final baseRatePerMs =
          (config.targetScore * 0.85) / config.roundDurationMs;
      final earned = baseRatePerMs * dtMs * _multiplier;
      _rawScore = math.min(config.targetScore.toDouble(), _rawScore + earned);
    } else {
      _perfectStreakMs = 0;
      _multiplier = 1.0;
      if (_wasInSafe && event == GuardianBalanceEvent.none) {
        event = GuardianBalanceEvent.leftSafeZone;
        feedback = 'Recentre doucement le téléphone';
      }
    }

    _wasInSafe = isInSafeZone;
    _wasInPerfect = isInPerfectZone;

    final scoreInt = _rawScore.round().clamp(0, config.targetScore);

    // 6. Échantillonnage fantôme (1 Hz)
    while (_elapsedMs >= _nextCheckpointMs &&
        _nextCheckpointMs <= config.roundDurationMs) {
      _checkpoints.add(GhostPoint(elapsedMs: _nextCheckpointMs, score: scoreInt));
      _nextCheckpointMs += 1000;
    }

    if (_elapsedMs >= config.roundDurationMs) {
      _isComplete = true;
      event = GuardianBalanceEvent.completed;
      if (_checkpoints.isEmpty || _checkpoints.last.elapsedMs < _elapsedMs) {
        _checkpoints.add(GhostPoint(elapsedMs: _elapsedMs, score: scoreInt));
      }
    }

    final stabilityPct = _elapsedMs > 0
        ? ((_safeTimeMs / _elapsedMs) * 100.0).clamp(0.0, 100.0)
        : 100.0;

    final snapshot = GuardianBalanceSnapshot(
      elapsedMs: _elapsedMs,
      remainingMs: math.max(0, config.roundDurationMs - _elapsedMs),
      score: scoreInt,
      orbX: orbX,
      orbY: orbY,
      tiltDeg: tiltDeg,
      tremorMs2: adjustedTremor,
      isInSafeZone: isInSafeZone,
      isInPerfectZone: isInPerfectZone,
      multiplier: _multiplier,
      stabilityPercent: stabilityPct,
      flaggedCheatCount: _flaggedCheatCount,
      cheatDurationMs: _cheatDurationMs,
      isPenaltyActive: isPenaltyActive,
      isComplete: _isComplete,
      event: event,
      feedbackMessage: feedback,
    );
    _lastSnapshot = snapshot;
    return snapshot;
  }
}
