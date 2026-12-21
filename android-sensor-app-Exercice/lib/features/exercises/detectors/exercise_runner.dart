import '../models/exercise_type.dart';
import '../models/ghost_run.dart';
import '../sensors/accelerometer_sample.dart';
import '../sensors/calibration_collector.dart';
import 'batch_a_thresholds.dart';
import 'guardian_balance_detector.dart';
import 'plank_statue_detector.dart';
import 'sit_up_rocket_detector.dart';
import 'squat_tower_detector.dart';
import 'wall_sit_detector.dart';

/// RÃ©sumÃ© d'affichage de configuration pour l'Ã©cran `ExerciseBriefScreen`.
class ExerciseBriefConfig {
  final int roundDurationMs;
  final int targetScore;
  final String detailHintFr;

  const ExerciseBriefConfig({
    required this.roundDurationMs,
    required this.targetScore,
    required this.detailHintFr,
  });

  static ExerciseBriefConfig forExercise(ExerciseType type, int difficulty) {
    switch (type) {
      case ExerciseType.guardianBalance:
        final c = GuardianBalanceConfig.forDifficulty(difficulty);
        return ExerciseBriefConfig(
          roundDurationMs: c.roundDurationMs,
          targetScore: c.targetScore,
          detailHintFr:
              'Zone de tolÃ©rance : Â±${c.safeTiltDeg.toStringAsFixed(0)}Â° Â· Calibration auto de ${type.calibrationSeconds} s.',
        );
      case ExerciseType.squatTower:
        final c = SquatTowerConfig.forDifficulty(difficulty);
        return ExerciseBriefConfig(
          roundDurationMs: c.roundDurationMs,
          targetScore: c.targetScore,
          detailHintFr:
              'Objectif : ${c.targetFloors} Ã©tages en ${c.roundDurationMs ~/ 1000} s Â· Rythme rÃ©gulier = +50 % Ã©tage dorÃ©.',
        );
      case ExerciseType.sitUpRocket:
        final c = SitUpRocketConfig.forDifficulty(difficulty);
        return ExerciseBriefConfig(
          roundDurationMs: c.roundDurationMs,
          targetScore: c.targetScore,
          detailHintFr:
              'Objectif : ${c.targetReps} abdos en ${c.roundDurationMs ~/ 1000} s Â· Inclinaison cible ${c.upTiltDeg.toStringAsFixed(0)}Â°.',
        );
      case ExerciseType.plankStatue:
        final c = PlankStatueThresholds.forDifficulty(difficulty);
        return ExerciseBriefConfig(
          roundDurationMs: c.roundDurationMs,
          targetScore: c.targetScore,
          detailHintFr:
              'Tiens ${c.roundDurationMs ~/ 1000} s immobile (tolÃ©rance Â±${c.safeTiltDeg.toStringAsFixed(0)}Â°).',
        );
      case ExerciseType.wallSit:
        final c = WallSitThresholds.forDifficulty(difficulty);
        return ExerciseBriefConfig(
          roundDurationMs: c.roundDurationMs,
          targetScore: c.targetScore,
          detailHintFr:
              'Tiens la chaise ${c.roundDurationMs ~/ 1000} s (tolÃ©rance Â±${c.safeTiltDeg.toStringAsFixed(0)}Â°).',
        );
      default:
        return ExerciseBriefConfig(
          roundDurationMs: 45000,
          targetScore: 1000,
          detailHintFr: 'BientÃ´t disponible.',
        );
    }
  }
}

/// Ã‰vÃ©nement gÃ©nÃ©rique de retour son/vibration produit par un dÃ©tecteur.
enum ExerciseRunnerEvent {
  none,
  perfectZoneEntered,
  leftSafeZone,
  repValid,
  tempoBonus,
  shakePenalty,
  completed,
}

/// InstantanÃ© HUD commun utilisÃ© par `ExercisePlayScreen`.
class ExerciseHudSnapshot {
  final int elapsedMs;
  final int remainingMs;
  final int score;
  final int targetScore;
  final double primaryMetric;
  final String stat2Label;
  final String stat2Value;
  final String stat3Label;
  final String stat3Value;
  final bool isWarning;
  final bool isPositive;
  final String statusMessage;
  final int flaggedCheatCount;
  final int cheatDurationMs;
  final bool isComplete;
  final ExerciseRunnerEvent event;

  const ExerciseHudSnapshot({
    required this.elapsedMs,
    required this.remainingMs,
    required this.score,
    required this.targetScore,
    required this.primaryMetric,
    required this.stat2Label,
    required this.stat2Value,
    required this.stat3Label,
    required this.stat3Value,
    required this.isWarning,
    required this.isPositive,
    required this.statusMessage,
    required this.flaggedCheatCount,
    required this.cheatDurationMs,
    required this.isComplete,
    required this.event,
  });
}

/// Adaptateur commun permettant Ã  `ExercisePlayScreen` d'exÃ©cuter n'importe
/// quel exercice sans dupliquer la calibration, le compte Ã  rebours ou `onPause`.
abstract class ExerciseRunner {
  int get roundDurationMs;
  int get targetScore;
  List<GhostPoint> get checkpoints;
  int get flaggedCheatCount;
  int get cheatDurationMs;
  ExerciseHudSnapshot get initialSnapshot;

  void resetTimestampAnchor();
  ExerciseHudSnapshot addSample(AccelerometerSample sample);

  /// UtilisÃ© par `ExercisePlayScreen` pour choisir le bon `CustomPainter`.
  GuardianBalanceSnapshot? get guardianSnapshot => null;
  SquatTowerSnapshot? get squatSnapshot => null;
  SitUpRocketSnapshot? get sitUpSnapshot => null;
  PlankStatueSnapshot? get plankSnapshot => null;
  WallSitSnapshot? get wallSitSnapshot => null;
}

ExerciseRunner createExerciseRunner({
  required ExerciseType type,
  required int difficulty,
  required CalibrationBaseline baseline,
}) {
  switch (type) {
    case ExerciseType.squatTower:
      return _SquatTowerRunner(
        SquatTowerDetector(
          config: SquatTowerConfig.forDifficulty(difficulty),
          baseline: baseline,
        ),
      );
    case ExerciseType.sitUpRocket:
      return _SitUpRocketRunner(
        SitUpRocketDetector(
          config: SitUpRocketConfig.forDifficulty(difficulty),
          baseline: baseline,
        ),
      );
    case ExerciseType.plankStatue:
      return _PlankStatueRunner(
        PlankStatueDetector(
          difficulty: difficulty,
          baseline: baseline,
        ),
      );
    case ExerciseType.wallSit:
      return _WallSitRunner(
        WallSitDetector(
          difficulty: difficulty,
          baseline: baseline,
        ),
      );
    case ExerciseType.guardianBalance:
    default:
      return _GuardianBalanceRunner(
        GuardianBalanceDetector(
          config: GuardianBalanceConfig.forDifficulty(difficulty),
          baseline: baseline,
        ),
      );
  }
}

class _GuardianBalanceRunner extends ExerciseRunner {
  final GuardianBalanceDetector detector;

  _GuardianBalanceRunner(this.detector);

  @override
  int get roundDurationMs => detector.config.roundDurationMs;

  @override
  int get targetScore => detector.config.targetScore;

  @override
  List<GhostPoint> get checkpoints => detector.checkpoints;

  @override
  int get flaggedCheatCount => detector.flaggedCheatCount;

  @override
  int get cheatDurationMs => detector.cheatDurationMs;

  @override
  GuardianBalanceSnapshot? get guardianSnapshot => detector.lastSnapshot;

  @override
  ExerciseHudSnapshot get initialSnapshot => ExerciseHudSnapshot(
        elapsedMs: 0,
        remainingMs: roundDurationMs,
        score: 0,
        targetScore: targetScore,
        primaryMetric: 100,
        stat2Label: 'Multiplicateur',
        stat2Value: 'Ã—1',
        stat3Label: 'StabilitÃ©',
        stat3Value: '100%',
        isWarning: false,
        isPositive: true,
        statusMessage: 'Zone parfaite ! Continue ainsi.',
        flaggedCheatCount: 0,
        cheatDurationMs: 0,
        isComplete: false,
        event: ExerciseRunnerEvent.none,
      );

  @override
  void resetTimestampAnchor() => detector.resetTimestampAnchor();

  @override
  ExerciseHudSnapshot addSample(AccelerometerSample sample) {
    final s = detector.addSample(sample);
    final event = switch (s.event) {
      GuardianBalanceEvent.enteredPerfectZone =>
        ExerciseRunnerEvent.perfectZoneEntered,
      GuardianBalanceEvent.leftSafeZone => ExerciseRunnerEvent.leftSafeZone,
      GuardianBalanceEvent.shakePenalty => ExerciseRunnerEvent.shakePenalty,
      GuardianBalanceEvent.completed => ExerciseRunnerEvent.completed,
      GuardianBalanceEvent.none => ExerciseRunnerEvent.none,
    };
    final msg = s.isPenaltyActive
        ? 'Secousse dÃ©tectÃ©e (${s.flaggedCheatCount}/5) â€” reste calme !'
        : (s.isInPerfectZone
            ? 'Zone parfaite ! Continue ainsi.'
            : (s.isInSafeZone
                ? 'Bien ! Rapproche l\'orbe du centre.'
                : 'Inclinaison ${s.tiltDeg.toStringAsFixed(0)}Â° â€” recentre doucement.'));

    return ExerciseHudSnapshot(
      elapsedMs: s.elapsedMs,
      remainingMs: s.remainingMs,
      score: s.score,
      targetScore: targetScore,
      primaryMetric: s.stabilityPercent,
      stat2Label: 'Multiplicateur',
      stat2Value:
          'Ã—${s.multiplier.toStringAsFixed(s.multiplier == s.multiplier.roundToDouble() ? 0 : 1)}',
      stat3Label: 'StabilitÃ©',
      stat3Value: '${s.stabilityPercent.round()}%',
      isWarning: s.isPenaltyActive,
      isPositive: s.isInPerfectZone,
      statusMessage: msg,
      flaggedCheatCount: s.flaggedCheatCount,
      cheatDurationMs: s.cheatDurationMs,
      isComplete: s.isComplete,
      event: event,
    );
  }
}

class _SitUpRocketRunner extends ExerciseRunner {
  final SitUpRocketDetector detector;

  _SitUpRocketRunner(this.detector);

  @override
  int get roundDurationMs => detector.config.roundDurationMs;

  @override
  int get targetScore => detector.config.targetScore;

  @override
  List<GhostPoint> get checkpoints => detector.checkpoints;

  @override
  int get flaggedCheatCount => detector.flaggedCheatCount;

  @override
  int get cheatDurationMs => detector.cheatDurationMs;

  @override
  SitUpRocketSnapshot? get sitUpSnapshot => detector.lastSnapshot;

  @override
  ExerciseHudSnapshot get initialSnapshot => ExerciseHudSnapshot(
        elapsedMs: 0,
        remainingMs: roundDurationMs,
        score: 0,
        targetScore: targetScore,
        primaryMetric: 0,
        stat2Label: 'Abdos',
        stat2Value: '0/${detector.config.targetReps}',
        stat3Label: 'Inclinaison',
        stat3Value: '0Â°',
        isWarning: false,
        isPositive: false,
        statusMessage: 'RelÃ¨ve le buste en douceur pour faire dÃ©coller la fusÃ©e !',
        flaggedCheatCount: 0,
        cheatDurationMs: 0,
        isComplete: false,
        event: ExerciseRunnerEvent.none,
      );

  @override
  void resetTimestampAnchor() => detector.resetTimestampAnchor();

  @override
  ExerciseHudSnapshot addSample(AccelerometerSample sample) {
    final s = detector.addSample(sample);
    final event = switch (s.event) {
      SitUpRocketEvent.repValid => ExerciseRunnerEvent.repValid,
      SitUpRocketEvent.shakeRejected => ExerciseRunnerEvent.shakePenalty,
      SitUpRocketEvent.completed => ExerciseRunnerEvent.completed,
      SitUpRocketEvent.none => ExerciseRunnerEvent.none,
    };

    final msg = s.feedbackMessage ??
        (s.phase == SitUpPhase.rising
            ? 'Bien montÃ© ! Redescends doucement au sol.'
            : 'Incline le buste vers ${detector.config.upTiltDeg.toStringAsFixed(0)}Â° pour dÃ©coller.');

    return ExerciseHudSnapshot(
      elapsedMs: s.elapsedMs,
      remainingMs: s.remainingMs,
      score: s.score,
      targetScore: targetScore,
      primaryMetric: s.reps.toDouble(),
      stat2Label: 'Abdos',
      stat2Value: '${s.reps}/${detector.config.targetReps}',
      stat3Label: 'Inclinaison',
      stat3Value: '${s.tiltDeg.toStringAsFixed(0)}Â°',
      isWarning: s.isPenaltyActive,
      isPositive: s.boostFlashActive || s.phase == SitUpPhase.rising,
      statusMessage: msg,
      flaggedCheatCount: s.flaggedCheatCount,
      cheatDurationMs: s.cheatDurationMs,
      isComplete: s.isComplete,
      event: event,
    );
  }
}

class _PlankStatueRunner extends ExerciseRunner {
  final PlankStatueDetector detector;

  _PlankStatueRunner(this.detector);

  @override
  int get roundDurationMs => detector.config.roundDurationMs;

  @override
  int get targetScore => detector.config.targetScore;

  @override
  List<GhostPoint> get checkpoints => detector.checkpoints;

  @override
  int get flaggedCheatCount => detector.flaggedCheatCount;

  @override
  int get cheatDurationMs => detector.cheatDurationMs;

  @override
  PlankStatueSnapshot? get plankSnapshot => detector.lastSnapshot;

  @override
  ExerciseHudSnapshot get initialSnapshot => ExerciseHudSnapshot(
        elapsedMs: 0,
        remainingMs: roundDurationMs,
        score: 0,
        targetScore: targetScore,
        primaryMetric: 100,
        stat2Label: 'Multiplicateur',
        stat2Value: 'Ã—1',
        stat3Label: 'Gainage',
        stat3Value: '100%',
        isWarning: false,
        isPositive: true,
        statusMessage: 'Reste immobile comme une statue !',
        flaggedCheatCount: 0,
        cheatDurationMs: 0,
        isComplete: false,
        event: ExerciseRunnerEvent.none,
      );

  @override
  void resetTimestampAnchor() => detector.resetTimestampAnchor();

  @override
  ExerciseHudSnapshot addSample(AccelerometerSample sample) {
    final s = detector.addSample(sample);
    final event = switch (s.event) {
      PlankStatueEvent.enteredPerfectZone =>
        ExerciseRunnerEvent.perfectZoneEntered,
      PlankStatueEvent.leftSafeZone => ExerciseRunnerEvent.leftSafeZone,
      PlankStatueEvent.shakePenalty => ExerciseRunnerEvent.shakePenalty,
      PlankStatueEvent.completed => ExerciseRunnerEvent.completed,
      PlankStatueEvent.none => ExerciseRunnerEvent.none,
    };
    final msg = s.isPenaltyActive
        ? 'Secousse dÃ©tectÃ©e (${s.flaggedCheatCount}/5) â€” respire et stabilise.'
        : (s.isInPerfectZone
            ? 'Gainage parfait ! Bouclier chargÃ©.'
            : (s.isInSafeZone
                ? 'Solide ! Reste bien stable.'
                : 'Recentre doucement ta posture (${s.tiltDeg.toStringAsFixed(0)}Â°).'));

    return ExerciseHudSnapshot(
      elapsedMs: s.elapsedMs,
      remainingMs: s.remainingMs,
      score: s.score,
      targetScore: targetScore,
      primaryMetric: s.holdPercent,
      stat2Label: 'Multiplicateur',
      stat2Value:
          'Ã—${s.multiplier.toStringAsFixed(s.multiplier == s.multiplier.roundToDouble() ? 0 : 1)}',
      stat3Label: 'Gainage',
      stat3Value: '${s.holdPercent.round()}%',
      isWarning: s.isPenaltyActive,
      isPositive: s.isInPerfectZone,
      statusMessage: msg,
      flaggedCheatCount: s.flaggedCheatCount,
      cheatDurationMs: s.cheatDurationMs,
      isComplete: s.isComplete,
      event: event,
    );
  }
}

class _WallSitRunner extends ExerciseRunner {
  final WallSitDetector detector;

  _WallSitRunner(this.detector);

  @override
  int get roundDurationMs => detector.config.roundDurationMs;

  @override
  int get targetScore => detector.config.targetScore;

  @override
  List<GhostPoint> get checkpoints => detector.checkpoints;

  @override
  int get flaggedCheatCount => detector.flaggedCheatCount;

  @override
  int get cheatDurationMs => detector.cheatDurationMs;

  @override
  WallSitSnapshot? get wallSitSnapshot => detector.lastSnapshot;

  @override
  ExerciseHudSnapshot get initialSnapshot => ExerciseHudSnapshot(
        elapsedMs: 0,
        remainingMs: roundDurationMs,
        score: 0,
        targetScore: targetScore,
        primaryMetric: 100,
        stat2Label: 'Multiplicateur',
        stat2Value: 'Ã—1',
        stat3Label: 'Tenue',
        stat3Value: '100%',
        isWarning: false,
        isPositive: true,
        statusMessage: 'Tiens la chaise Ã  90Â° sans bouger !',
        flaggedCheatCount: 0,
        cheatDurationMs: 0,
        isComplete: false,
        event: ExerciseRunnerEvent.none,
      );

  @override
  void resetTimestampAnchor() => detector.resetTimestampAnchor();

  @override
  ExerciseHudSnapshot addSample(AccelerometerSample sample) {
    final s = detector.addSample(sample);
    final event = switch (s.event) {
      WallSitEvent.enteredPerfectZone => ExerciseRunnerEvent.perfectZoneEntered,
      WallSitEvent.leftSafeZone => ExerciseRunnerEvent.leftSafeZone,
      WallSitEvent.shakePenalty => ExerciseRunnerEvent.shakePenalty,
      WallSitEvent.completed => ExerciseRunnerEvent.completed,
      WallSitEvent.none => ExerciseRunnerEvent.none,
    };
    final msg = s.isPenaltyActive
        ? 'Secousse dÃ©tectÃ©e (${s.flaggedCheatCount}/5) â€” garde les cuisses stables.'
        : (s.isInPerfectZone
            ? 'Chaise parfaite ! L\'Ã©nergie grimpe vite.'
            : (s.isInSafeZone
                ? 'Tiens bon ! Respire calmement.'
                : 'Angle instable (${s.tiltDeg.toStringAsFixed(0)}Â°) â€” stabilise les genoux.'));

    return ExerciseHudSnapshot(
      elapsedMs: s.elapsedMs,
      remainingMs: s.remainingMs,
      score: s.score,
      targetScore: targetScore,
      primaryMetric: s.holdPercent,
      stat2Label: 'Multiplicateur',
      stat2Value:
          'Ã—${s.multiplier.toStringAsFixed(s.multiplier == s.multiplier.roundToDouble() ? 0 : 1)}',
      stat3Label: 'Tenue',
      stat3Value: '${s.holdPercent.round()}%',
      isWarning: s.isPenaltyActive,
      isPositive: s.isInPerfectZone,
      statusMessage: msg,
      flaggedCheatCount: s.flaggedCheatCount,
      cheatDurationMs: s.cheatDurationMs,
      isComplete: s.isComplete,
      event: event,
    );
  }
}

class _SquatTowerRunner extends ExerciseRunner {
  final SquatTowerDetector detector;

  _SquatTowerRunner(this.detector);

  @override
  int get roundDurationMs => detector.config.roundDurationMs;

  @override
  int get targetScore => detector.config.targetScore;

  @override
  List<GhostPoint> get checkpoints => detector.checkpoints;

  @override
  int get flaggedCheatCount => detector.flaggedCheatCount;

  @override
  int get cheatDurationMs => detector.cheatDurationMs;

  @override
  SquatTowerSnapshot? get squatSnapshot => detector.lastSnapshot;

  @override
  ExerciseHudSnapshot get initialSnapshot => ExerciseHudSnapshot(
        elapsedMs: 0,
        remainingMs: roundDurationMs,
        score: 0,
        targetScore: targetScore,
        primaryMetric: 0,
        stat2Label: 'Ã‰tages',
        stat2Value: '0/${detector.config.targetFloors}',
        stat3Label: 'Bonus',
        stat3Value: '0',
        isWarning: false,
        isPositive: false,
        statusMessage: 'Descends doucement puis remonte pour poser un Ã©tage !',
        flaggedCheatCount: 0,
        cheatDurationMs: 0,
        isComplete: false,
        event: ExerciseRunnerEvent.none,
      );

  @override
  void resetTimestampAnchor() => detector.resetTimestampAnchor();

  @override
  ExerciseHudSnapshot addSample(AccelerometerSample sample) {
    final s = detector.addSample(sample);
    final event = switch (s.event) {
      SquatTowerEvent.repValid => ExerciseRunnerEvent.repValid,
      SquatTowerEvent.tempoBonus => ExerciseRunnerEvent.tempoBonus,
      SquatTowerEvent.shakeRejected => ExerciseRunnerEvent.shakePenalty,
      SquatTowerEvent.completed => ExerciseRunnerEvent.completed,
      SquatTowerEvent.none => ExerciseRunnerEvent.none,
    };

    String msg;
    if (s.isPenaltyActive) {
      msg = s.feedbackMessage ??
          'Secousse dÃ©tectÃ©e (${s.flaggedCheatCount}/5) â€” fais des squats fluides.';
    } else if (s.feedbackMessage != null) {
      msg = s.feedbackMessage!;
    } else {
      msg = switch (s.phase) {
        SquatPhase.descending => 'Descente dÃ©tectÃ©e... tiens le contrÃ´le !',
        SquatPhase.bottom => 'En bas ! Pousse fort pour remonter.',
        SquatPhase.ascending => 'RemontÃ©e â€” Ã©tage presque validÃ© !',
        SquatPhase.idle =>
          'EnchaÃ®ne un squat fluide (${s.floors}/${detector.config.targetFloors} Ã©tages).',
      };
    }

    return ExerciseHudSnapshot(
      elapsedMs: s.elapsedMs,
      remainingMs: s.remainingMs,
      score: s.score,
      targetScore: targetScore,
      primaryMetric: s.floors.toDouble(),
      stat2Label: 'Ã‰tages',
      stat2Value: '${s.floors}/${detector.config.targetFloors}',
      stat3Label: 'Bonus dorÃ©s',
      stat3Value: '${s.bonusFloors}',
      isWarning: s.isPenaltyActive,
      isPositive: s.event == SquatTowerEvent.tempoBonus ||
          s.event == SquatTowerEvent.repValid ||
          s.tempoStreak >= 2,
      statusMessage: msg,
      flaggedCheatCount: s.flaggedCheatCount,
      cheatDurationMs: s.cheatDurationMs,
      isComplete: s.isComplete,
      event: event,
    );
  }
}
