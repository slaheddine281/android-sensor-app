import 'dart:math' as math;
import '../models/ghost_run.dart';
import '../sensors/accelerometer_sample.dart';
import '../sensors/calibration_collector.dart';
import '../sensors/gravity_filter.dart';
import 'batch_a_thresholds.dart';

/// Configuration par niveau pour Sit-up Rocket (pilotée par `SitUpRocketThresholds`).
class SitUpRocketConfig {
  final int difficulty;
  final int roundDurationMs;
  final int targetReps;
  final int pointsPerRep;
  final double upTiltDeg;
  final double downReturnDeg;
  final double maxSideRollDeg;
  final int minRepIntervalMs;
  final int fastCheatIntervalMs;
  final double maxSpikeMs2;
  final double gravityTauSeconds;
  final double tiltSmoothMs;
  final int penaltyWindowMs;
  final int shakeCooldownMs;
  final int boostFlashMs;

  const SitUpRocketConfig({
    required this.difficulty,
    required this.roundDurationMs,
    required this.targetReps,
    required this.pointsPerRep,
    required this.upTiltDeg,
    required this.downReturnDeg,
    required this.maxSideRollDeg,
    required this.minRepIntervalMs,
    required this.fastCheatIntervalMs,
    required this.maxSpikeMs2,
    required this.gravityTauSeconds,
    required this.tiltSmoothMs,
    required this.penaltyWindowMs,
    required this.shakeCooldownMs,
    required this.boostFlashMs,
  });

  int get targetScore => targetReps * pointsPerRep;

  factory SitUpRocketConfig.forDifficulty(int difficulty) {
    final d = difficulty.clamp(1, 5);
    return SitUpRocketConfig(
      difficulty: d,
      roundDurationMs: SitUpRocketThresholds.roundDurationMs,
      targetReps: SitUpRocketThresholds.targetRepsFor(d),
      pointsPerRep: SitUpRocketThresholds.pointsPerRep,
      upTiltDeg: SitUpRocketThresholds.upTiltDegFor(d),
      downReturnDeg: SitUpRocketThresholds.downReturnDegFor(d),
      maxSideRollDeg: SitUpRocketThresholds.maxSideRollDeg,
      minRepIntervalMs: SitUpRocketThresholds.minRepIntervalMs,
      fastCheatIntervalMs: SitUpRocketThresholds.fastCheatIntervalMs,
      maxSpikeMs2: SitUpRocketThresholds.maxSpikeMs2,
      gravityTauSeconds: SitUpRocketThresholds.gravityTauSeconds,
      tiltSmoothMs: SitUpRocketThresholds.tiltSmoothMs,
      penaltyWindowMs: SitUpRocketThresholds.penaltyWindowMs,
      shakeCooldownMs: SitUpRocketThresholds.shakeCooldownMs,
      boostFlashMs: SitUpRocketThresholds.boostFlashMs,
    );
  }
}

enum SitUpPhase { lying, rising }

enum SitUpRocketEvent {
  none,
  repValid,
  shakeRejected,
  completed,
}

class SitUpRocketSnapshot {
  final int elapsedMs;
  final int remainingMs;
  final int score;
  final int reps;
  final int targetReps;
  final double tiltDeg;
  final double sideRollDeg;
  final double liveFlame; // 0..1 intensité réacteur selon l'inclinaison
  final double altitudeRatio; // 0..1+ progression fusée
  final bool boostFlashActive;
  final SitUpPhase phase;
  final int flaggedCheatCount;
  final int cheatDurationMs;
  final bool isPenaltyActive;
  final bool isComplete;
  final SitUpRocketEvent event;
  final String? feedbackMessage;

  const SitUpRocketSnapshot({
    required this.elapsedMs,
    required this.remainingMs,
    required this.score,
    required this.reps,
    required this.targetReps,
    required this.tiltDeg,
    required this.sideRollDeg,
    required this.liveFlame,
    required this.altitudeRatio,
    required this.boostFlashActive,
    required this.phase,
    required this.flaggedCheatCount,
    required this.cheatDurationMs,
    required this.isPenaltyActive,
    required this.isComplete,
    required this.event,
    this.feedbackMessage,
  });
}

/// Détecteur pur Dart d'abdos par inclinaison (téléphone à plat sur la poitrine).
/// - Calcule l'angle 3D entre la gravité filtrée et la position allongée calibrée
/// - Hystérésis (`lying → rising → repValid`)
/// - Anti-cheat : pic de secousse, roulis latéral excessif, intervalle min matériel
class SitUpRocketDetector {
  final SitUpRocketConfig config;
  final CalibrationBaseline baseline;
  late final GravityFilter _filter;

  late final Vec3 _gHat;
  late final Vec3 _sideAxis;

  int? _startTimestampNs;
  int _lastTimestampNs = 0;
  int _elapsedMs = 0;

  double _smoothedTiltDeg = 0.0;
  SitUpPhase _phase = SitUpPhase.lying;
  bool _cycleHadSpike = false;
  bool _cycleHadExcessiveRoll = false;
  int _lastValidRepMs = -99999;
  int _boostRemainingMs = 0;

  int _reps = 0;
  int _score = 0;

  int _flaggedCheatCount = 0;
  int _cheatDurationMs = 0;
  int _penaltyRemainingMs = 0;
  int _lastShakeMs = -99999;

  int _nextCheckpointMs = 1000;
  final List<GhostPoint> _checkpoints = [];

  bool _isComplete = false;
  SitUpRocketSnapshot? _lastSnapshot;

  SitUpRocketDetector({
    required this.config,
    required this.baseline,
  }) {
    _filter = GravityFilter(tauSeconds: config.gravityTauSeconds);
    _gHat = baseline.neutralGravityUnit.magnitude > 1e-6
        ? baseline.neutralGravityUnit.normalized
        : const Vec3(0, 0, 1);

    // Axe latéral (X du téléphone en portrait) projeté orthogonalement à gHat
    final rawSide = _gHat.x.abs() < 0.85 ? const Vec3(1, 0, 0) : const Vec3(0, 1, 0);
    _sideAxis = (rawSide - _gHat * rawSide.dot(_gHat)).normalized;
  }

  List<GhostPoint> get checkpoints => List.unmodifiable(_checkpoints);
  int get flaggedCheatCount => _flaggedCheatCount;
  int get cheatDurationMs => _cheatDurationMs;
  bool get isComplete => _isComplete;
  SitUpRocketSnapshot? get lastSnapshot => _lastSnapshot;

  void resetTimestampAnchor() {
    _lastTimestampNs = 0;
  }

  SitUpRocketSnapshot addSample(AccelerometerSample sample) {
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

    if (_penaltyRemainingMs > 0) {
      final consume = math.min(_penaltyRemainingMs, dtMs.round());
      _penaltyRemainingMs -= consume;
      _cheatDurationMs += consume;
    }
    if (_boostRemainingMs > 0) {
      _boostRemainingMs = math.max(0, _boostRemainingMs - dtMs.round());
    }

    // Angle 3D entre la gravité actuelle et la position de calibration
    final gNow = filtered.gravity.magnitude > 1e-6
        ? filtered.gravity.normalized
        : _gHat;
    final cosAngle = gNow.dot(_gHat).clamp(-1.0, 1.0);
    final rawTiltDeg = math.acos(cosAngle) * (180.0 / math.pi);

    // Composante de roulis latéral (téléphone basculé sur le côté)
    final sideSin = gNow.dot(_sideAxis).abs().clamp(0.0, 1.0);
    final sideRollDeg = math.asin(sideSin) * (180.0 / math.pi);

    // Lissage léger de l'angle
    final alpha = dtMs > 0 ? math.exp(-dtMs / config.tiltSmoothMs) : 0.7;
    _smoothedTiltDeg = alpha * _smoothedTiltDeg + (1.0 - alpha) * rawTiltDeg;

    final linearMag = filtered.linear.magnitude;
    SitUpRocketEvent event = SitUpRocketEvent.none;
    String? feedback;

    // Anti-cheat : secousse brutale
    if (linearMag > config.maxSpikeMs2 &&
        (_elapsedMs - _lastShakeMs) >= config.shakeCooldownMs) {
      _registerPenalty();
      _cycleHadSpike = true;
      event = SitUpRocketEvent.shakeRejected;
      feedback = 'Mouvement trop brusque — reste fluide.';
      _phase = SitUpPhase.lying;
      _cycleHadSpike = false;
      _cycleHadExcessiveRoll = false;
    } else {
      if (_phase == SitUpPhase.rising) {
        if (sideRollDeg > config.maxSideRollDeg) {
          _cycleHadExcessiveRoll = true;
        }
        if (linearMag > config.maxSpikeMs2) {
          _cycleHadSpike = true;
        }
      }

      switch (_phase) {
        case SitUpPhase.lying:
          if (_smoothedTiltDeg >= config.upTiltDeg) {
            _phase = SitUpPhase.rising;
            _cycleHadSpike = false;
            _cycleHadExcessiveRoll = sideRollDeg > config.maxSideRollDeg;
          }
          break;

        case SitUpPhase.rising:
          if (_smoothedTiltDeg <= config.downReturnDeg) {
            final outcome = _finalizeRep();
            event = outcome.$1;
            feedback = outcome.$2;
            _phase = SitUpPhase.lying;
            _cycleHadSpike = false;
            _cycleHadExcessiveRoll = false;
          }
          break;
      }
    }

    // Fantôme (1 Hz)
    while (_elapsedMs >= _nextCheckpointMs &&
        _nextCheckpointMs <= config.roundDurationMs) {
      _checkpoints.add(GhostPoint(elapsedMs: _nextCheckpointMs, score: _score));
      _nextCheckpointMs += 1000;
    }

    if (_elapsedMs >= config.roundDurationMs) {
      _isComplete = true;
      event = SitUpRocketEvent.completed;
      if (_checkpoints.isEmpty || _checkpoints.last.elapsedMs < _elapsedMs) {
        _checkpoints.add(GhostPoint(elapsedMs: _elapsedMs, score: _score));
      }
    }

    final liveFlame = ((_smoothedTiltDeg - config.downReturnDeg) /
            math.max(1.0, config.upTiltDeg - config.downReturnDeg))
        .clamp(0.0, 1.0);
    final altitudeRatio = config.targetReps > 0
        ? ((_reps + (_phase == SitUpPhase.rising ? 0.35 : liveFlame * 0.2)) /
                config.targetReps)
            .clamp(0.0, 1.35)
        : 0.0;

    final snapshot = SitUpRocketSnapshot(
      elapsedMs: _elapsedMs,
      remainingMs: math.max(0, config.roundDurationMs - _elapsedMs),
      score: _score,
      reps: _reps,
      targetReps: config.targetReps,
      tiltDeg: _smoothedTiltDeg,
      sideRollDeg: sideRollDeg,
      liveFlame: liveFlame,
      altitudeRatio: altitudeRatio,
      boostFlashActive: _boostRemainingMs > 0,
      phase: _phase,
      flaggedCheatCount: _flaggedCheatCount,
      cheatDurationMs: _cheatDurationMs,
      isPenaltyActive: _penaltyRemainingMs > 0,
      isComplete: _isComplete,
      event: event,
      feedbackMessage: feedback,
    );
    _lastSnapshot = snapshot;
    return snapshot;
  }

  (SitUpRocketEvent, String?) _finalizeRep() {
    if (_cycleHadSpike) {
      _registerPenalty();
      return (SitUpRocketEvent.shakeRejected, 'Secousse détectée — reste fluide.');
    }
    if (_cycleHadExcessiveRoll) {
      _registerPenalty();
      return (
        SitUpRocketEvent.shakeRejected,
        'Garde le téléphone à plat sur la poitrine (évite de le tourner).'
      );
    }

    final sinceLast = _elapsedMs - _lastValidRepMs;
    if (_lastValidRepMs >= 0 && sinceLast < config.minRepIntervalMs) {
      if (sinceLast < config.fastCheatIntervalMs) {
        _registerPenalty();
        return (
          SitUpRocketEvent.shakeRejected,
          'Trop rapide ! Contrôle la montée et la descente.'
        );
      }
      return (SitUpRocketEvent.none, 'Prends ton temps pour valider l\'abdo.');
    }

    _lastValidRepMs = _elapsedMs;
    _reps++;
    _score += config.pointsPerRep;
    _boostRemainingMs = config.boostFlashMs;
    return (
      SitUpRocketEvent.repValid,
      'Décollage ! Abdo #$_reps validé (+${config.pointsPerRep} pts).'
    );
  }

  void _registerPenalty() {
    _flaggedCheatCount++;
    _lastShakeMs = _elapsedMs;
    _penaltyRemainingMs = config.penaltyWindowMs;
  }
}
