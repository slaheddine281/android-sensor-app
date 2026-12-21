import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../models/user_notification.dart';
import '../../../state/app_state_provider.dart';
import '../detectors/exercise_runner.dart';
import '../detectors/guardian_balance_detector.dart';
import '../detectors/plank_statue_detector.dart';
import '../detectors/sit_up_rocket_detector.dart';
import '../detectors/squat_tower_detector.dart';
import '../detectors/wall_sit_detector.dart';
import '../exercises_scope.dart';
import '../models/exercise_type.dart';
import '../models/ghost_run.dart';
import '../sensors/accelerometer_sample.dart';
import '../sensors/accelerometer_source.dart';
import '../sensors/calibration_collector.dart';
import '../sensors/feedback_service.dart';
import '../widgets/countdown_calibration_overlay.dart';
import '../widgets/ghost_race_bar.dart';
import '../widgets/guardian_orb_canvas.dart';
import '../widgets/missing_sensor_view.dart';
import '../widgets/pause_overlay.dart';
import '../widgets/plank_statue_canvas.dart';
import '../widgets/sit_up_rocket_canvas.dart';
import '../widgets/squat_tower_canvas.dart';
import '../widgets/wall_sit_canvas.dart';
import 'exercise_results_screen.dart';

enum _PlayPhase {
  checking,
  missingSensor,
  calibrating,
  countdown,
  playing,
  paused,
  finishing,
}

/// Écran de jeu unifié (portrait verrouillé, écran allumé, capteurs coupés en `onPause`).
/// Tous les exercices s'exécutent via [ExerciseRunner].
class ExercisePlayScreen extends StatefulWidget {
  final ExerciseType type;
  final int difficulty;

  const ExercisePlayScreen({
    super.key,
    required this.type,
    required this.difficulty,
  });

  @override
  State<ExercisePlayScreen> createState() => _ExercisePlayScreenState();
}

class _ExercisePlayScreenState extends State<ExercisePlayScreen>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final ExerciseBriefConfig _briefConfig;
  late final CalibrationCollector _calibrator;
  late final ExerciseFeedbackService _feedback;

  AccelerometerSource? _sensorSource;
  StreamSubscription<AccelerometerSample>? _sensorSub;
  Timer? _countdownTimer;

  ExerciseRunner? _runner;
  ExerciseHudSnapshot? _hud;
  GhostRun? _ghost;
  DateTime? _sessionStartedAt;

  _PlayPhase _phase = _PlayPhase.checking;
  int _countdownValue = 3;
  double _calibrationProgress = 0.0;
  bool _pausedByLifecycle = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _briefConfig =
        ExerciseBriefConfig.forExercise(widget.type, widget.difficulty);
    _calibrator = CalibrationCollector(
      durationMs: widget.type.calibrationSeconds * 1000,
    );
    _feedback = ExerciseFeedbackService();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);

    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

    WidgetsBinding.instance.addPostFrameCallback((_) => _initialize());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sensorSource = context.exercises.sensorSource;
    _feedback.soundEnabled = context.exercises.soundEnabled;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden) {
      _stopListening();
      _sensorSource?.setKeepScreenOn(false);
      _countdownTimer?.cancel();
      if (_phase == _PlayPhase.playing ||
          _phase == _PlayPhase.calibrating ||
          _phase == _PlayPhase.countdown) {
        _pausedByLifecycle = true;
        setState(() => _phase = _PlayPhase.paused);
      }
    } else if (state == AppLifecycleState.resumed && _pausedByLifecycle) {
      // Reprise manuelle via le bouton Reprendre
    }
  }

  Future<void> _initialize() async {
    final source = _sensorSource;
    if (source == null) return;

    _ghost = await context.exercises.loadGhostFor(
      widget.type,
      widget.difficulty,
    );

    final available = await source.hasAccelerometer();
    if (!mounted) return;
    if (!available) {
      setState(() => _phase = _PlayPhase.missingSensor);
      return;
    }

    await source.setKeepScreenOn(true);
    _startCalibration();
  }

  void _startCalibration() {
    _countdownTimer?.cancel();
    _calibrator.reset();
    _runner = null;
    _hud = null;
    _calibrationProgress = 0.0;
    _pausedByLifecycle = false;

    setState(() => _phase = _PlayPhase.calibrating);
    _startListening();
  }

  void _startListening() {
    _stopListening();
    final source = _sensorSource;
    if (source == null) return;

    _sensorSub = source.stream(rate: SensorSamplingRate.game).listen(
      _onSample,
      onError: (_) {
        if (!mounted) return;
        _stopListening();
        setState(() => _phase = _PlayPhase.missingSensor);
      },
    );
  }

  void _stopListening() {
    _sensorSub?.cancel();
    _sensorSub = null;
  }

  void _onSample(AccelerometerSample sample) {
    if (!mounted) return;

    if (_phase == _PlayPhase.calibrating) {
      final baseline = _calibrator.addSample(sample);
      setState(() => _calibrationProgress = _calibrator.progress);
      if (baseline != null) {
        final runner = createExerciseRunner(
          type: widget.type,
          difficulty: widget.difficulty,
          baseline: baseline,
        );
        _runner = runner;
        _hud = runner.initialSnapshot;
        _startCountdown();
      }
      return;
    }

    if (_phase == _PlayPhase.playing && _runner != null) {
      final snap = _runner!.addSample(sample);
      setState(() => _hud = snap);

      switch (snap.event) {
        case ExerciseRunnerEvent.perfectZoneEntered:
          _feedback.perfectZoneEntered();
          break;
        case ExerciseRunnerEvent.leftSafeZone:
          _feedback.driftWarning();
          break;
        case ExerciseRunnerEvent.repValid:
          _feedback.repValid();
          break;
        case ExerciseRunnerEvent.tempoBonus:
          _feedback.tempoBonus();
          break;
        case ExerciseRunnerEvent.shakePenalty:
          _feedback.shakePenalty();
          break;
        case ExerciseRunnerEvent.completed:
          _finishSession();
          break;
        case ExerciseRunnerEvent.none:
          break;
      }
    }
  }

  void _startCountdown() {
    _countdownTimer?.cancel();
    setState(() {
      _phase = _PlayPhase.countdown;
      _countdownValue = 3;
    });
    _feedback.countdownTick();

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_countdownValue > 1) {
        setState(() => _countdownValue--);
        _feedback.countdownTick();
      } else if (_countdownValue == 1) {
        setState(() => _countdownValue = 0); // GO !
        _feedback.goSignal();
      } else {
        timer.cancel();
        _sessionStartedAt = DateTime.now();
        _runner?.resetTimestampAnchor();
        setState(() => _phase = _PlayPhase.playing);
      }
    });
  }

  void _pauseGame() {
    if (_phase != _PlayPhase.playing &&
        _phase != _PlayPhase.calibrating &&
        _phase != _PlayPhase.countdown) {
      return;
    }
    _countdownTimer?.cancel();
    _stopListening();
    _sensorSource?.setKeepScreenOn(false);
    setState(() => _phase = _PlayPhase.paused);
  }

  Future<void> _resumeGame() async {
    _pausedByLifecycle = false;
    await _sensorSource?.setKeepScreenOn(true);
    if (!mounted) return;
    if (_runner == null) {
      _startCalibration();
    } else {
      _runner!.resetTimestampAnchor();
      _startListening();
      setState(() => _phase = _PlayPhase.playing);
    }
  }

  Future<void> _finishSession() async {
    if (_phase == _PlayPhase.finishing) return;
    setState(() => _phase = _PlayPhase.finishing);
    _stopListening();
    _countdownTimer?.cancel();
    await _sensorSource?.setKeepScreenOn(false);

    if (!mounted) return;
    final user = context.auth.currentUser ??
        (context.users.allUsers.isNotEmpty
            ? context.users.allUsers.first
            : null);
    final runner = _runner;
    final hud = _hud;

    if (user == null || runner == null || hud == null) {
      Navigator.of(context).pop();
      return;
    }

    final outcome = await context.exercises.recordSession(
      userId: user.id,
      type: widget.type,
      difficulty: widget.difficulty,
      startedAt: _sessionStartedAt ?? DateTime.now(),
      durationMs: hud.elapsedMs,
      expectedDurationMs: runner.roundDurationMs,
      score: hud.score,
      targetScore: runner.targetScore,
      primaryMetric: hud.primaryMetric,
      flaggedCheatCount: runner.flaggedCheatCount,
      cheatDurationMs: runner.cheatDurationMs,
      checkpoints: runner.checkpoints,
      currentUserLevel: user.level,
    );

    await _feedback.sessionComplete(valid: outcome.session.isValid);

    if (!mounted) return;

    if (outcome.leveledUp && outcome.newLevel > user.level) {
      await context.auth.updateCurrentProfile(
        updatedUser: user.copyWith(level: outcome.newLevel),
        userState: context.users,
        notificationState: context.notifications,
      );
      if (!mounted) return;
      context.notifications.addNotification(
        title: 'Niveau supérieur !',
        message: 'Bravo ! Vous avez atteint le niveau ${outcome.newLevel}.',
        type: NotificationType.profileUpdated,
        relatedUserId: user.id,
      );
    }

    if (outcome.dailyMixBonusAwarded) {
      context.notifications.addNotification(
        title: 'Daily Mix complété !',
        message: '+${outcome.dailyMixBonusXp} XP bonus ajoutés à votre profil.',
        type: NotificationType.profileUpdated,
        relatedUserId: user.id,
      );
    }

    for (final badge in outcome.newlyUnlockedBadges) {
      context.notifications.addNotification(
        title: 'Badge débloqué : ${badge.titleFr}',
        message: badge.descriptionFr,
        type: NotificationType.profileUpdated,
        relatedUserId: user.id,
      );
    }

    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => ExerciseResultsScreen(
          outcome: outcome,
          targetScore: runner.targetScore,
          ghost: _ghost,
        ),
      ),
    );
  }

  Future<void> _quitGame() async {
    _countdownTimer?.cancel();
    _stopListening();
    await _sensorSource?.setKeepScreenOn(false);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _countdownTimer?.cancel();
    _stopListening();
    _sensorSource?.setKeepScreenOn(false);
    _pulseController.dispose();
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    super.dispose();
  }

  Widget _buildActiveCanvas(double pulseValue) {
    final runner = _runner;
    switch (widget.type) {
      case ExerciseType.squatTower:
        final snap = runner?.squatSnapshot ??
            SquatTowerSnapshot(
              elapsedMs: 0,
              remainingMs: _briefConfig.roundDurationMs,
              score: 0,
              floors: 0,
              bonusFloors: 0,
              targetFloors:
                  SquatTowerConfig.forDifficulty(widget.difficulty).targetFloors,
              tempoStreak: 0,
              verticalAccel: 0,
              cycleProgress: 0,
              phase: SquatPhase.idle,
              builtFloors: const [],
              flaggedCheatCount: 0,
              cheatDurationMs: 0,
              isPenaltyActive: false,
              isComplete: false,
              event: SquatTowerEvent.none,
            );
        return SquatTowerCanvas(snapshot: snap, pulseValue: pulseValue);

      case ExerciseType.sitUpRocket:
        final snap = runner?.sitUpSnapshot ??
            SitUpRocketSnapshot(
              elapsedMs: 0,
              remainingMs: _briefConfig.roundDurationMs,
              score: 0,
              reps: 0,
              targetReps:
                  SitUpRocketConfig.forDifficulty(widget.difficulty).targetReps,
              tiltDeg: 0,
              sideRollDeg: 0,
              liveFlame: 0,
              altitudeRatio: 0,
              boostFlashActive: false,
              phase: SitUpPhase.lying,
              flaggedCheatCount: 0,
              cheatDurationMs: 0,
              isPenaltyActive: false,
              isComplete: false,
              event: SitUpRocketEvent.none,
            );
        return SitUpRocketCanvas(snapshot: snap, pulseValue: pulseValue);

      case ExerciseType.plankStatue:
        final snap = runner?.plankSnapshot ??
            PlankStatueSnapshot(
              elapsedMs: 0,
              remainingMs: _briefConfig.roundDurationMs,
              score: 0,
              orbX: 0,
              orbY: 0,
              tiltDeg: 0,
              tremorMs2: 0,
              multiplier: 1.0,
              holdPercent: 100,
              isInSafeZone: true,
              isInPerfectZone: true,
              flaggedCheatCount: 0,
              cheatDurationMs: 0,
              isPenaltyActive: false,
              isComplete: false,
              event: PlankStatueEvent.none,
            );
        return Center(
          child: PlankStatueCanvas(snapshot: snap, pulseValue: pulseValue),
        );

      case ExerciseType.wallSit:
        final snap = runner?.wallSitSnapshot ??
            WallSitSnapshot(
              elapsedMs: 0,
              remainingMs: _briefConfig.roundDurationMs,
              score: 0,
              driftX: 0,
              driftY: 0,
              tiltDeg: 0,
              tremorMs2: 0,
              multiplier: 1.0,
              holdPercent: 100,
              chargeRatio: 0,
              isInSafeZone: true,
              isInPerfectZone: true,
              flaggedCheatCount: 0,
              cheatDurationMs: 0,
              isPenaltyActive: false,
              isComplete: false,
              event: WallSitEvent.none,
            );
        return Center(
          child: WallSitCanvas(snapshot: snap, pulseValue: pulseValue),
        );

      case ExerciseType.guardianBalance:
      default:
        final snap = runner?.guardianSnapshot ??
            GuardianBalanceSnapshot(
              elapsedMs: 0,
              remainingMs: _briefConfig.roundDurationMs,
              score: 0,
              orbX: 0,
              orbY: 0,
              tiltDeg: 0,
              tremorMs2: 0,
              isInSafeZone: true,
              isInPerfectZone: true,
              multiplier: 1.0,
              stabilityPercent: 100,
              flaggedCheatCount: 0,
              cheatDurationMs: 0,
              isPenaltyActive: false,
              isComplete: false,
              event: GuardianBalanceEvent.none,
            );
        return Center(
          child: GuardianOrbCanvas(snapshot: snap, pulseValue: pulseValue),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final soundEnabled = context.exercises.soundEnabled;
    final hud = _hud ??
        ExerciseHudSnapshot(
          elapsedMs: 0,
          remainingMs: _briefConfig.roundDurationMs,
          score: 0,
          targetScore: _briefConfig.targetScore,
          primaryMetric: 0,
          stat2Label: widget.type.metricLabelFr,
          stat2Value: '0',
          stat3Label: 'Bonus',
          stat3Value: '0',
          isWarning: false,
          isPositive: false,
          statusMessage: '',
          flaggedCheatCount: 0,
          cheatDurationMs: 0,
          isComplete: false,
          event: ExerciseRunnerEvent.none,
        );

    final ghostScore = _ghost?.scoreAt(hud.elapsedMs) ?? 0;

    return PopScope(
      canPop: _phase == _PlayPhase.missingSensor,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _phase != _PlayPhase.paused) {
          _pauseGame();
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF07111E),
        body: Stack(
          children: [
            Container(
              decoration: const BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(0, -0.2),
                  radius: 1.2,
                  colors: [
                    AppColors.navyHeader,
                    Color(0xFF0A1828),
                    Color(0xFF050B14),
                  ],
                ),
              ),
            ),

            if (_phase == _PlayPhase.missingSensor)
              SafeArea(
                child: MissingSensorView(onBack: _quitGame),
              )
            else if (_phase == _PlayPhase.checking)
              const Center(
                child: CircularProgressIndicator(color: AppColors.primaryLight),
              )
            else
              SafeArea(
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  child: Column(
                    children: [
                      // Barre supérieure minimaliste
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          IconButton(
                            onPressed: _pauseGame,
                            icon: const Icon(Icons.pause_rounded,
                                color: Colors.white, size: 28),
                          ),
                          Column(
                            children: [
                              Text(
                                '${(hud.remainingMs / 1000).ceil()} s',
                                style: AppTextStyles.displayMedium.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                '${widget.type.title} · Niv. ${widget.difficulty}',
                                style: AppTextStyles.labelSmall.copyWith(
                                  color: AppColors.textWhite70,
                                ),
                              ),
                            ],
                          ),
                          IconButton(
                            onPressed: () {
                              final next = !soundEnabled;
                              _feedback.soundEnabled = next;
                              context.exercises.setSoundEnabled(next);
                              setState(() {});
                            },
                            icon: Icon(
                              soundEnabled
                                  ? Icons.volume_up_rounded
                                  : Icons.volume_off_rounded,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 10),

                      if (_phase == _PlayPhase.playing ||
                          _phase == _PlayPhase.paused ||
                          _phase == _PlayPhase.finishing) ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _buildHudStat('Score', '${hud.score}', Colors.white),
                            _buildHudStat(
                              hud.stat2Label,
                              hud.stat2Value,
                              hud.isPositive
                                  ? AppColors.secondary
                                  : AppColors.primaryLight,
                            ),
                            _buildHudStat(
                              hud.stat3Label,
                              hud.stat3Value,
                              hud.isWarning
                                  ? AppColors.error
                                  : AppColors.tertiary,
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        GhostRaceBar(
                          playerScore: hud.score,
                          ghostScore: ghostScore,
                          targetScore: hud.targetScore,
                          hasGhost: _ghost != null,
                        ),
                      ],

                      Expanded(
                        child: (_phase == _PlayPhase.calibrating ||
                                _phase == _PlayPhase.countdown)
                            ? CountdownCalibrationOverlay(
                                isCalibrating: _phase == _PlayPhase.calibrating,
                                calibrationProgress: _calibrationProgress,
                                countdownValue: _countdownValue,
                                holdHint: widget.type.holdInstructionFr,
                              )
                            : AnimatedBuilder(
                                animation: _pulseController,
                                builder: (context, _) {
                                  return _buildActiveCanvas(
                                    _pulseController.value,
                                  );
                                },
                              ),
                      ),

                      if (_phase == _PlayPhase.playing)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: (hud.isWarning
                                    ? AppColors.error
                                    : (hud.isPositive
                                        ? AppColors.secondary
                                        : AppColors.navyCard))
                                .withValues(alpha: hud.isWarning ? 0.25 : 0.65),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: hud.isWarning
                                  ? AppColors.error
                                  : (hud.isPositive
                                      ? AppColors.secondary
                                      : const Color(0xFF334155)),
                            ),
                          ),
                          child: Text(
                            hud.statusMessage,
                            textAlign: TextAlign.center,
                            style: AppTextStyles.labelLarge.copyWith(
                              fontSize: 13.5,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              ),

            if (_phase == _PlayPhase.paused)
              PauseOverlay(
                onResume: _resumeGame,
                onRestart: _startCalibration,
                onQuit: _quitGame,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildHudStat(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          label,
          style: AppTextStyles.labelSmall.copyWith(
            color: AppColors.textWhite70,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: AppTextStyles.titleLarge.copyWith(
            color: color,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}
