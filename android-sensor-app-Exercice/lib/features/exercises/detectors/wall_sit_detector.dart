import 'dart:math' as math;
import '../models/ghost_run.dart';
import '../sensors/accelerometer_sample.dart';
import '../sensors/calibration_collector.dart';
import '../sensors/gravity_filter.dart';
import 'batch_a_thresholds.dart';

enum WallSitEvent {
  none,
  enteredPerfectZone,
  leftSafeZone,
  shakePenalty,
  completed,
}

class WallSitSnapshot {
  final int elapsedMs;
  final int remainingMs;
  final int score;
  final double driftX; // normalisé : 1.0 = bord de la zone de confort
  final double driftY;
  final double tiltDeg;
  final double tremorMs2;
  final double multiplier;
  final double holdPercent; // 0..100
  final double chargeRatio; // 0..1 jauge d'endurance
  final bool isInSafeZone;
  final bool isInPerfectZone;
  final int flaggedCheatCount;
  final int cheatDurationMs;
  final bool isPenaltyActive;
  final bool isComplete;
  final WallSitEvent event;

  const WallSitSnapshot({
    required this.elapsedMs,
    required this.remainingMs,
    required this.score,
    required this.driftX,
    required this.driftY,
    required this.tiltDeg,
    required this.tremorMs2,
    required this.multiplier,
    required this.holdPercent,
    required this.chargeRatio,
    required this.isInSafeZone,
    required this.isInPerfectZone,
    required this.flaggedCheatCount,
    required this.cheatDurationMs,
    required this.isPenaltyActive,
    required this.isComplete,
    required this.event,
  });
}

/// Détecteur pur Dart pour **Wall Sit** (chaise contre le mur).
/// Téléphone posé à plat sur la cuisse, écran vers le haut.
class WallSitDetector {
  final int difficulty;
  final StaticHoldThresholds config;
  final CalibrationBaseline baseline;
  late final GravityFilter _filter;

  late final Vec3 _gHat;
  late final Vec3 _axisRight;
  late final Vec3 _axisUp;

  int? _startTimestampNs;
  int _lastTimestampNs = 0;
  int _elapsedMs = 0;
  double _rawScore = 0;
  double _safeTimeMs = 0;
  double _perfectStreakMs = 0;
  double _multiplier = 1.0;

  bool _wasInSafe = true;
  bool _wasInPerfect = false;
  bool _isComplete = false;

  int _flaggedCheatCount = 0;
  int _cheatDurationMs = 0;
  int _lastShakeMs = -99999;
  int _penaltyRemainingMs = 0;

  int _nextCheckpointMs = 1000;
  final List<GhostPoint> _checkpoints = [];
  WallSitSnapshot? _lastSnapshot;

  WallSitDetector({
    required this.difficulty,
    required this.baseline,
    StaticHoldThresholds? customConfig,
  }) : config = customConfig ?? WallSitThresholds.forDifficulty(difficulty) {
    _filter = GravityFilter(tauSeconds: config.gravityTauSeconds);
    _gHat = baseline.neutralGravityUnit.magnitude > 1e-6
        ? baseline.neutralGravityUnit.normalized
        : const Vec3(0, 0, 1);
    final refX = _gHat.x.abs() < 0.85 ? const Vec3(1, 0, 0) : const Vec3(0, 1, 0);
    _axisRight = (refX - _gHat * refX.dot(_gHat)).normalized;
    _axisUp = _cross(_gHat, _axisRight).normalized;
  }

  List<GhostPoint> get checkpoints => List.unmodifiable(_checkpoints);
  int get flaggedCheatCount => _flaggedCheatCount;
  int get cheatDurationMs => _cheatDurationMs;
  bool get isComplete => _isComplete;
  WallSitSnapshot? get lastSnapshot => _lastSnapshot;

  static Vec3 _cross(Vec3 a, Vec3 b) => Vec3(
        a.y * b.z - a.z * b.y,
        a.z * b.x - a.x * b.z,
        a.x * b.y - a.y * b.x,
      );

  void resetTimestampAnchor() {
    _lastTimestampNs = 0;
  }

  WallSitSnapshot addSample(AccelerometerSample sample) {
    if (_isComplete && _lastSnapshot != null) return _lastSnapshot!;

    final filtered = _filter.update(sample);

    double dtMs = 20.0;
    if (_startTimestampNs == null) {
      _startTimestampNs = sample.timestampNs;
      _lastTimestampNs = sample.timestampNs;
      dtMs = 0.0;
    } else if (_lastTimestampNs == 0) {
      _lastTimestampNs = sample.timestampNs;
      dtMs = 0.0;
    } else {
      final rawDtNs = sample.timestampNs - _lastTimestampNs;
      dtMs = rawDtNs <= 0 ? 0.0 : (rawDtNs / 1e6).clamp(0.0, 200.0);
      _lastTimestampNs = sample.timestampNs;
    }

    _elapsedMs = math.min(config.roundDurationMs, _elapsedMs + dtMs.round());

    final gNow = filtered.gravity.magnitude > 1e-6
        ? filtered.gravity.normalized
        : _gHat;
    final tiltDeg =
        math.acos(gNow.dot(_gHat).clamp(-1.0, 1.0)) * (180.0 / math.pi);

    final linearMag = filtered.linear.magnitude;
    final adjustedTremor =
        math.max(0.0, linearMag - baseline.noiseFloor * 0.6);

    final sinSafe =
        math.sin(config.safeTiltDeg * math.pi / 180.0).clamp(0.05, 1.0);
    final rawX = gNow.dot(_axisRight) / sinSafe;
    final rawY = -gNow.dot(_axisUp) / sinSafe;
    final r = math.sqrt(rawX * rawX + rawY * rawY);
    final clampedR = r.clamp(0.0, 1.55);
    final scale = r > 1e-6 ? clampedR / r : 1.0;

    WallSitEvent event = WallSitEvent.none;
    if (linearMag > config.shakeThresholdMs2 &&
        (_elapsedMs - _lastShakeMs) >= config.shakeCooldownMs) {
      _flaggedCheatCount++;
      _lastShakeMs = _elapsedMs;
      _penaltyRemainingMs = config.penaltyWindowMs;
      _multiplier = 1.0;
      _perfectStreakMs = 0;
      event = WallSitEvent.shakePenalty;
    }

    if (_penaltyRemainingMs > 0) {
      final consume = math.min(_penaltyRemainingMs, dtMs.round());
      _penaltyRemainingMs -= consume;
      _cheatDurationMs += consume;
    }

    final isPenaltyActive = _penaltyRemainingMs > 0;
    final isInSafeZone = !isPenaltyActive &&
        tiltDeg <= config.safeTiltDeg &&
        adjustedTremor <= config.tremorLimitMs2;
    final isInPerfectZone = isInSafeZone &&
        clampedR <= config.perfectRadiusFactor &&
        adjustedTremor <= config.tremorLimitMs2 * config.perfectTremorFactor;

    if (isInSafeZone) {
      _safeTimeMs += dtMs;
      if (isInPerfectZone) {
        _perfectStreakMs += dtMs;
        if (_perfectStreakMs >= config.multiplier2ThresholdMs) {
          _multiplier = 2.0;
        } else if (_perfectStreakMs >= config.multiplier15ThresholdMs) {
          _multiplier = 1.5;
        }
        if (!_wasInPerfect && event == WallSitEvent.none) {
          event = WallSitEvent.enteredPerfectZone;
        }
      } else {
        _perfectStreakMs = math.max(0.0, _perfectStreakMs - dtMs * 0.5);
        if (_perfectStreakMs < config.multiplier15ThresholdMs * 0.75) {
          _multiplier = 1.0;
        }
      }
      final baseRate =
          (config.targetScore * config.baseRateFactor) / config.roundDurationMs;
      _rawScore = math.min(
        config.targetScore.toDouble(),
        _rawScore + baseRate * dtMs * _multiplier,
      );
    } else {
      _perfectStreakMs = 0;
      _multiplier = 1.0;
      if (_wasInSafe && event == WallSitEvent.none) {
        event = WallSitEvent.leftSafeZone;
      }
    }

    _wasInSafe = isInSafeZone;
    _wasInPerfect = isInPerfectZone;

    final scoreInt = _rawScore.round().clamp(0, config.targetScore);

    while (_elapsedMs >= _nextCheckpointMs &&
        _nextCheckpointMs <= config.roundDurationMs) {
      _checkpoints.add(GhostPoint(elapsedMs: _nextCheckpointMs, score: scoreInt));
      _nextCheckpointMs += 1000;
    }

    if (_elapsedMs >= config.roundDurationMs) {
      _isComplete = true;
      event = WallSitEvent.completed;
      if (_checkpoints.isEmpty || _checkpoints.last.elapsedMs < _elapsedMs) {
        _checkpoints.add(GhostPoint(elapsedMs: _elapsedMs, score: scoreInt));
      }
    }

    final holdPct = _elapsedMs > 0
        ? ((_safeTimeMs / _elapsedMs) * 100.0).clamp(0.0, 100.0)
        : 100.0;
    final chargeRatio = (scoreInt / config.targetScore).clamp(0.0, 1.0);

    final snapshot = WallSitSnapshot(
      elapsedMs: _elapsedMs,
      remainingMs: math.max(0, config.roundDurationMs - _elapsedMs),
      score: scoreInt,
      driftX: rawX * scale,
      driftY: rawY * scale,
      tiltDeg: tiltDeg,
      tremorMs2: adjustedTremor,
      multiplier: _multiplier,
      holdPercent: holdPct,
      chargeRatio: chargeRatio,
      isInSafeZone: isInSafeZone,
      isInPerfectZone: isInPerfectZone,
      flaggedCheatCount: _flaggedCheatCount,
      cheatDurationMs: _cheatDurationMs,
      isPenaltyActive: isPenaltyActive,
      isComplete: _isComplete,
      event: event,
    );
    _lastSnapshot = snapshot;
    return snapshot;
  }
}
