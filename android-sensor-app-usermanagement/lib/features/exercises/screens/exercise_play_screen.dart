import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../models/user_notification.dart';
import '../../../state/app_state_provider.dart';
import '../detectors/guardian_balance_detector.dart';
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
import 'exercise_results_screen.dart';

enum _PlayPhase { checking, missingSensor, calibrating, countdown, playing, paused, finishing }

/// Écran de jeu en direct (portrait verrouillé, écran allumé, capteurs coupés en `onPause`).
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
  late final GuardianBalanceConfig _config;
  late final CalibrationCollector _calibrator;
  late final ExerciseFeedbackService _feedback;

  AccelerometerSource? _sensorSource;
  StreamSubscription<AccelerometerSample>? _sensorSub;
  Timer? _countdownTimer;

  GuardianBalanceDetector? _detector;
  GuardianBalanceSnapshot? _snapshot;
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

    _config = GuardianBalanceConfig.forDifficulty(widget.difficulty);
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
      // Désinscription propre des capteurs en arrière-plan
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
      // L'utilisateur décide de reprendre manuellement via le bouton Reprendre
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
    _detector = null;
    _snapshot = null;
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
        _detector = GuardianBalanceDetector(
          config: _config,
          baseline: baseline,
        );
        _startCountdown();
      }
      return;
    }

    if (_phase == _PlayPhase.playing && _detector != null) {
      final snap = _detector!.addSample(sample);
      setState(() => _snapshot = snap);

      switch (snap.event) {
        case GuardianBalanceEvent.enteredPerfectZone:
          _feedback.perfectZoneEntered();
          break;
        case GuardianBalanceEvent.leftSafeZone:
          _feedback.driftWarning();
          break;
        case GuardianBalanceEvent.shakePenalty:
          _feedback.shakePenalty();
          break;
        case GuardianBalanceEvent.completed:
          _finishSession();
          break;
        case GuardianBalanceEvent.none:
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
        _detector?.resetTimestampAnchor();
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
    if (_detector == null) {
      _startCalibration();
    } else {
      _detector!.resetTimestampAnchor();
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
    final detector = _detector;
    final snap = _snapshot;

    if (user == null || detector == null || snap == null) {
      Navigator.of(context).pop();
      return;
    }

    final outcome = await context.exercises.recordSession(
      userId: user.id,
      type: widget.type,
      difficulty: widget.difficulty,
      startedAt: _sessionStartedAt ?? DateTime.now(),
      durationMs: snap.elapsedMs,
      expectedDurationMs: _config.roundDurationMs,
      score: snap.score,
      targetScore: _config.targetScore,
      primaryMetric: snap.stabilityPercent,
      flaggedCheatCount: detector.flaggedCheatCount,
      cheatDurationMs: detector.cheatDurationMs,
      checkpoints: detector.checkpoints,
      currentUserLevel: user.level,
    );

    await _feedback.sessionComplete(valid: outcome.session.isValid);

    if (!mounted) return;

    // Met à jour profiles.level uniquement en cas de montée de niveau (ne baisse jamais)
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
          targetScore: _config.targetScore,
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

  @override
  Widget build(BuildContext context) {
    final soundEnabled = context.exercises.soundEnabled;
    final snap = _snapshot ??
        GuardianBalanceSnapshot(
          elapsedMs: 0,
          remainingMs: _config.roundDurationMs,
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

    final ghostScore = _ghost?.scoreAt(snap.elapsedMs) ?? 0;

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
            // Arrière-plan radial futuriste assorti au Splash / Face ID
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
                  padding: const EdgeInsets.symmetric(
                      horizontal: 20, vertical: 12),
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
                                '${(snap.remainingMs / 1000).ceil()} s',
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

                      // Score + Multiplicateur + Stabilité
                      if (_phase == _PlayPhase.playing ||
                          _phase == _PlayPhase.paused ||
                          _phase == _PlayPhase.finishing) ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _buildHudStat('Score', '${snap.score}', Colors.white),
                            _buildHudStat(
                              'Multiplicateur',
                              '×${snap.multiplier.toStringAsFixed(snap.multiplier == snap.multiplier.roundToDouble() ? 0 : 1)}',
                              snap.multiplier > 1.0
                                  ? AppColors.secondary
                                  : AppColors.primaryLight,
                            ),
                            _buildHudStat(
                              'Stabilité',
                              '${snap.stabilityPercent.round()}%',
                              snap.isInSafeZone
                                  ? AppColors.secondary
                                  : AppColors.tertiary,
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        GhostRaceBar(
                          playerScore: snap.score,
                          ghostScore: ghostScore,
                          targetScore: _config.targetScore,
                          hasGhost: _ghost != null,
                        ),
                      ],

                      // Zone centrale
                      Expanded(
                        child: (_phase == _PlayPhase.calibrating ||
                                _phase == _PlayPhase.countdown)
                            ? CountdownCalibrationOverlay(
                                isCalibrating: _phase == _PlayPhase.calibrating,
                                calibrationProgress: _calibrationProgress,
                                countdownValue: _countdownValue,
                                holdHint: widget.type.holdInstructionFr,
                              )
                            : Center(
                                child: AnimatedBuilder(
                                  animation: _pulseController,
                                  builder: (context, _) {
                                    return GuardianOrbCanvas(
                                      snapshot: snap,
                                      pulseValue: _pulseController.value,
                                    );
                                  },
                                ),
                              ),
                      ),

                      // Message d'état / anti-cheat en bas
                      if (_phase == _PlayPhase.playing)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: (snap.isPenaltyActive
                                    ? AppColors.error
                                    : (snap.isInPerfectZone
                                        ? AppColors.secondary
                                        : AppColors.navyCard))
                                .withValues(alpha: snap.isPenaltyActive ? 0.25 : 0.65),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: snap.isPenaltyActive
                                  ? AppColors.error
                                  : (snap.isInPerfectZone
                                      ? AppColors.secondary
                                      : const Color(0xFF334155)),
                            ),
                          ),
                          child: Text(
                            snap.isPenaltyActive
                                ? 'Secousse détectée (${snap.flaggedCheatCount}/5) — reste calme !'
                                : (snap.isInPerfectZone
                                    ? 'Zone parfaite ! Continue ainsi.'
                                    : (snap.isInSafeZone
                                        ? 'Bien ! Rapproche l\'orbe du centre.'
                                        : 'Inclinaison ${snap.tiltDeg.toStringAsFixed(0)}° — recentre doucement.')),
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
