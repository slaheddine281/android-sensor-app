import 'dart:math' as math;
import '../models/ghost_run.dart';
import '../sensors/accelerometer_sample.dart';
import '../sensors/calibration_collector.dart';
import '../sensors/gravity_filter.dart';

/// Paramètres de difficulté pour Squat Tower (niveaux 1 à 5).
/// Seuils volontairement tolérants : téléphone plaqué contre la poitrine =
/// faible amplitude verticale (souvent 0,8 à 2,2 m/s²).
class SquatTowerConfig {
  final int difficulty;
  final int roundDurationMs;
  final int targetFloors;
  final int pointsPerFloor;
  final int bonusFloorExtraPoints;
  final double downThresholdMs2;
  final double bottomReturnMs2;
  final double upThresholdMs2;
  final double upReturnMs2;
  final int minRepIntervalMs;
  final int postRepRefractoryMs;
  final double maxSpikeMs2;
  final double tempoToleranceFraction;
  final int penaltyWindowMs;

  const SquatTowerConfig({
    required this.difficulty,
    this.roundDurationMs = 45000,
    required this.targetFloors,
    this.pointsPerFloor = 50,
    this.bonusFloorExtraPoints = 25,
    required this.downThresholdMs2,
    this.bottomReturnMs2 = -0.05,
    required this.upThresholdMs2,
    this.upReturnMs2 = 0.22,
    this.minRepIntervalMs = 1000,
    this.postRepRefractoryMs = 320,
    this.maxSpikeMs2 = 18.0,
    this.tempoToleranceFraction = 0.25,
    this.penaltyWindowMs = 700,
  });

  int get targetScore => targetFloors * pointsPerFloor;

  factory SquatTowerConfig.forDifficulty(int difficulty) {
    switch (difficulty.clamp(1, 5)) {
      case 1:
        return const SquatTowerConfig(
          difficulty: 1,
          targetFloors: 8,
          downThresholdMs2: 0.75,
          upThresholdMs2: 0.60,
        );
      case 2:
        return const SquatTowerConfig(
          difficulty: 2,
          targetFloors: 10,
          downThresholdMs2: 0.85,
          upThresholdMs2: 0.68,
        );
      case 3:
        return const SquatTowerConfig(
          difficulty: 3,
          targetFloors: 12,
          downThresholdMs2: 0.95,
          upThresholdMs2: 0.76,
        );
      case 4:
        return const SquatTowerConfig(
          difficulty: 4,
          targetFloors: 15,
          downThresholdMs2: 1.05,
          upThresholdMs2: 0.85,
        );
      case 5:
      default:
        return const SquatTowerConfig(
          difficulty: 5,
          targetFloors: 18,
          downThresholdMs2: 1.15,
          upThresholdMs2: 0.95,
        );
    }
  }
}

enum SquatPhase { idle, descending, bottom, ascending }

enum SquatTowerEvent {
  none,
  repValid,
  tempoBonus,
  shakeRejected,
  completed,
}

class SquatFloorEntry {
  final int index;
  final bool isBonus;

  const SquatFloorEntry({required this.index, required this.isBonus});
}

class SquatTowerSnapshot {
  final int elapsedMs;
  final int remainingMs;
  final int score;
  final int floors;
  final int bonusFloors;
  final int targetFloors;
  final int tempoStreak;
  final double verticalAccel;
  final double cycleProgress; // 0..1 indicateur visuel de descente/remontée
  final SquatPhase phase;
  final List<SquatFloorEntry> builtFloors;
  final int flaggedCheatCount;
  final int cheatDurationMs;
  final bool isPenaltyActive;
  final bool isComplete;
  final SquatTowerEvent event;
  final String? feedbackMessage;

  const SquatTowerSnapshot({
    required this.elapsedMs,
    required this.remainingMs,
    required this.score,
    required this.floors,
    required this.bonusFloors,
    required this.targetFloors,
    required this.tempoStreak,
    required this.verticalAccel,
    required this.cycleProgress,
    required this.phase,
    required this.builtFloors,
    required this.flaggedCheatCount,
    required this.cheatDurationMs,
    required this.isPenaltyActive,
    required this.isComplete,
    required this.event,
    this.feedbackMessage,
  });
}

/// Détecteur pur Dart de squats (téléphone plaqué contre la poitrine).
/// - Projection verticale sur la gravité calibrée (`dot(lin, ĝ_cal)`)
/// - Lissage léger pour tolérer les petits mouvements poitrine
/// - Machine à états 3 phases + hystérésis (`idle → descending → bottom → ascending`)
/// - Anti-cheat par intervalle min (timestamps matériels), pic brutal, et secousse latérale
class SquatTowerDetector {
  final SquatTowerConfig config;
  final CalibrationBaseline baseline;
  final GravityFilter _filter = GravityFilter(tauSeconds: 0.45);

  late final Vec3 _gHat;
  late final Vec3 _axisSideA;
  late final Vec3 _axisSideB;

  int? _startTimestampNs;
  int _lastTimestampNs = 0;
  int _elapsedMs = 0;

  double _smoothedVert = 0.0;
  SquatPhase _phase = SquatPhase.idle;
  int _phaseStartMs = 0;
  int _lastValidRepMs = -99999;
  int _refractoryUntilMs = 0;

  // Suivi d'anti-cheat pendant un cycle de squat
  double _cycleVertPeak = 0.0;
  double _cycleLatPeak = 0.0;
  bool _cycleHadSpike = false;

  int _floors = 0;
  int _bonusFloors = 0;
  int _score = 0;
  int _tempoStreak = 0;
  final List<int> _recentIntervalsMs = [];
  final List<SquatFloorEntry> _builtFloors = [];

  int _flaggedCheatCount = 0;
  int _cheatDurationMs = 0;
  int _penaltyRemainingMs = 0;
  int _lastShakeMs = -99999;

  int _nextCheckpointMs = 1000;
  final List<GhostPoint> _checkpoints = [];

  bool _isComplete = false;
  SquatTowerSnapshot? _lastSnapshot;

  SquatTowerDetector({
    required this.config,
    required this.baseline,
  }) {
    _gHat = baseline.neutralGravityUnit.magnitude > 1e-6
        ? baseline.neutralGravityUnit.normalized
        : const Vec3(0, 1, 0);
    final ref = _gHat.x.abs() < 0.85 ? const Vec3(1, 0, 0) : const Vec3(0, 0, 1);
    _axisSideA = (ref - _gHat * ref.dot(_gHat)).normalized;
    _axisSideB = _cross(_gHat, _axisSideA).normalized;
  }

  List<GhostPoint> get checkpoints => List.unmodifiable(_checkpoints);
  int get flaggedCheatCount => _flaggedCheatCount;
  int get cheatDurationMs => _cheatDurationMs;
  bool get isComplete => _isComplete;
  SquatTowerSnapshot? get lastSnapshot => _lastSnapshot;

  static Vec3 _cross(Vec3 a, Vec3 b) => Vec3(
        a.y * b.z - a.z * b.y,
        a.z * b.x - a.x * b.z,
        a.x * b.y - a.y * b.x,
      );

  void resetTimestampAnchor() {
    _lastTimestampNs = 0;
  }

  SquatTowerSnapshot addSample(AccelerometerSample sample) {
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

    // Projection sur l'axe vertical calibré + composante latérale
    final rawVert = filtered.linear.dot(_gHat);
    final sideA = filtered.linear.dot(_axisSideA);
    final sideB = filtered.linear.dot(_axisSideB);
    final lateralMag = math.sqrt(sideA * sideA + sideB * sideB);
    final totalLinMag = filtered.linear.magnitude;

    // Lissage exponentiel léger (réduit le bruit tout en gardant la réactivité)
    final smoothAlpha = dtMs > 0 ? math.exp(-dtMs / 55.0) : 0.7;
    _smoothedVert = smoothAlpha * _smoothedVert + (1.0 - smoothAlpha) * rawVert;

    if (_penaltyRemainingMs > 0) {
      final consume = math.min(_penaltyRemainingMs, dtMs.round());
      _penaltyRemainingMs -= consume;
      _cheatDurationMs += consume;
    }

    SquatTowerEvent event = SquatTowerEvent.none;
    String? feedback;

    // Anti-cheat : secousse globale brutale (> 18 m/s²)
    if (totalLinMag > config.maxSpikeMs2 &&
        (_elapsedMs - _lastShakeMs) >= 900) {
      _registerShakePenalty('Secousse détectée — garde le téléphone plaqué.');
      event = SquatTowerEvent.shakeRejected;
      feedback = 'Mouvement trop brusque, ralentis.';
      _resetCycle();
    } else if (_elapsedMs >= _refractoryUntilMs) {
      // Timeout anti-blocage si l'utilisateur s'arrête à mi-squat
      if (_phase != SquatPhase.idle && (_elapsedMs - _phaseStartMs) > 4500) {
        _resetCycle();
      }

      if (_phase != SquatPhase.idle) {
        _cycleVertPeak = math.max(_cycleVertPeak, _smoothedVert.abs());
        _cycleLatPeak = math.max(_cycleLatPeak, lateralMag);
        if (totalLinMag > config.maxSpikeMs2) {
          _cycleHadSpike = true;
        }
      }

      switch (_phase) {
        case SquatPhase.idle:
          if (_smoothedVert <= -config.downThresholdMs2) {
            _phase = SquatPhase.descending;
            _phaseStartMs = _elapsedMs;
            _cycleVertPeak = _smoothedVert.abs();
            _cycleLatPeak = lateralMag;
            _cycleHadSpike = false;
          }
          break;

        case SquatPhase.descending:
          if (_smoothedVert >= config.upThresholdMs2) {
            // Squat fluide sans plateau prolongé en bas
            _phase = SquatPhase.ascending;
            _phaseStartMs = _elapsedMs;
          } else if (_smoothedVert >= config.bottomReturnMs2) {
            _phase = SquatPhase.bottom;
            _phaseStartMs = _elapsedMs;
          }
          break;

        case SquatPhase.bottom:
          if (_smoothedVert >= config.upThresholdMs2) {
            _phase = SquatPhase.ascending;
            _phaseStartMs = _elapsedMs;
          }
          break;

        case SquatPhase.ascending:
          if (_smoothedVert <= config.upReturnMs2) {
            final outcome = _finalizeRepAttempt();
            event = outcome.$1;
            feedback = outcome.$2;
            _resetCycle();
          }
          break;
      }
    }

    // Échantillonnage fantôme (1 Hz)
    while (_elapsedMs >= _nextCheckpointMs &&
        _nextCheckpointMs <= config.roundDurationMs) {
      _checkpoints.add(GhostPoint(elapsedMs: _nextCheckpointMs, score: _score));
      _nextCheckpointMs += 1000;
    }

    if (_elapsedMs >= config.roundDurationMs) {
      _isComplete = true;
      event = SquatTowerEvent.completed;
      if (_checkpoints.isEmpty || _checkpoints.last.elapsedMs < _elapsedMs) {
        _checkpoints.add(GhostPoint(elapsedMs: _elapsedMs, score: _score));
      }
    }

    final cycleProgress = switch (_phase) {
      SquatPhase.idle => 0.0,
      SquatPhase.descending => 0.35,
      SquatPhase.bottom => 0.65,
      SquatPhase.ascending => 0.90,
    };

    final snapshot = SquatTowerSnapshot(
      elapsedMs: _elapsedMs,
      remainingMs: math.max(0, config.roundDurationMs - _elapsedMs),
      score: _score,
      floors: _floors,
      bonusFloors: _bonusFloors,
      targetFloors: config.targetFloors,
      tempoStreak: _tempoStreak,
      verticalAccel: _smoothedVert,
      cycleProgress: cycleProgress,
      phase: _phase,
      builtFloors: List.unmodifiable(_builtFloors),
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

  (SquatTowerEvent, String?) _finalizeRepAttempt() {
    // 1. Rejet des pics violents dans la fenêtre du cycle
    if (_cycleHadSpike) {
      _registerShakePenalty('Pic trop brutal détecté.');
      return (SquatTowerEvent.shakeRejected, 'Mouvement trop brusque, ralentis.');
    }

    // 2. Anti-cheat latéral (tolérant pour l'inclinaison naturelle du buste)
    final isLateralShake =
        _cycleLatPeak > 2.6 && _cycleLatPeak > _cycleVertPeak * 2.5;
    if (isLateralShake) {
      _registerShakePenalty('Secousse latérale détectée.');
      return (
        SquatTowerEvent.shakeRejected,
        'Reste bien vertical, évite les secousses latérales.'
      );
    }

    // 3. Intervalle minimal entre répétitions (timestamps matériels)
    final sinceLastRep = _elapsedMs - _lastValidRepMs;
    if (_lastValidRepMs >= 0 && sinceLastRep < config.minRepIntervalMs) {
      if (sinceLastRep < 650) {
        _registerShakePenalty('Cadence trop rapide.');
        return (
          SquatTowerEvent.shakeRejected,
          'Trop rapide ! Contrôle la descente et la remontée.'
        );
      }
      return (SquatTowerEvent.none, 'Ralentis légèrement pour valider l\'étage.');
    }

    // 4. Répétition valide ! Calcul du bonus de tempo régulier
    bool earnedBonus = false;
    if (_lastValidRepMs >= 0) {
      final intervalMs = sinceLastRep;
      if (_recentIntervalsMs.isNotEmpty) {
        final avgMs = _recentIntervalsMs.reduce((a, b) => a + b) /
            _recentIntervalsMs.length;
        final lower = avgMs * (1.0 - config.tempoToleranceFraction);
        final upper = avgMs * (1.0 + config.tempoToleranceFraction);
        if (intervalMs >= 1200 &&
            intervalMs <= 5000 &&
            intervalMs >= lower &&
            intervalMs <= upper) {
          earnedBonus = true;
        }
      }
      _recentIntervalsMs.add(intervalMs.clamp(1000, 6000));
      if (_recentIntervalsMs.length > 3) {
        _recentIntervalsMs.removeAt(0);
      }
    }

    _lastValidRepMs = _elapsedMs;
    _refractoryUntilMs = _elapsedMs + config.postRepRefractoryMs;
    _floors++;

    if (earnedBonus) {
      _bonusFloors++;
      _tempoStreak++;
      _score += config.pointsPerFloor + config.bonusFloorExtraPoints;
      _builtFloors.add(SquatFloorEntry(index: _floors, isBonus: true));
      return (
        SquatTowerEvent.tempoBonus,
        'Étage doré +${config.pointsPerFloor + config.bonusFloorExtraPoints} pts ! Tempo parfait.'
      );
    } else {
      _tempoStreak = 0;
      _score += config.pointsPerFloor;
      _builtFloors.add(SquatFloorEntry(index: _floors, isBonus: false));
      return (
        SquatTowerEvent.repValid,
        'Étage $_floors posé ! Garde ce rythme.'
      );
    }
  }

  void _registerShakePenalty(String _) {
    _flaggedCheatCount++;
    _lastShakeMs = _elapsedMs;
    _penaltyRemainingMs = config.penaltyWindowMs;
    _tempoStreak = 0;
  }

  void _resetCycle() {
    _phase = SquatPhase.idle;
    _cycleVertPeak = 0.0;
    _cycleLatPeak = 0.0;
    _cycleHadSpike = false;
  }
}
