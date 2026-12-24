import 'package:flutter/foundation.dart';
import '../gamification/exercises_repository.dart';
import '../gamification/gamification_engine.dart';
import '../models/exercise_badge.dart';
import '../models/exercise_progress.dart';
import '../models/exercise_session.dart';
import '../models/exercise_type.dart';
import '../models/ghost_run.dart';
import '../sensors/accelerometer_source.dart';
import '../sensors/android_sensor_source.dart';

/// État centralisé du module Exercices (`ChangeNotifier`), isolé par utilisateur.
class ExercisesState extends ChangeNotifier {
  final ExercisesRepository _repository;
  final AccelerometerSource sensorSource;

  String? _activeUserId;
  ExerciseProgress? _progress;
  List<ExerciseSession> _sessions = [];
  Map<String, List<String>> _dailyMixClaims = {};
  final Map<String, GhostRun> _ghostCache = {};
  bool _soundEnabled = true;
  bool _isLoading = false;
  bool _isSyncing = false;
  int _pendingSyncCount = 0;

  ExercisesState({
    ExercisesRepository? repository,
    AccelerometerSource? sensorSource,
  })  : _repository = repository ?? ExercisesRepository(),
        sensorSource = sensorSource ?? AndroidSensorSource();

  String? get activeUserId => _activeUserId;
  ExerciseProgress? get progress => _progress;
  List<ExerciseSession> get sessions => List.unmodifiable(_sessions);
  bool get soundEnabled => _soundEnabled;
  bool get isLoading => _isLoading;
  bool get isSyncing => _isSyncing;
  int get pendingSyncCount => _pendingSyncCount;

  /// État du Daily Mix du jour (selon la date locale de l'appareil).
  DailyMixStatus dailyMixForDate([DateTime? now]) {
    final dateKey = formatLocalDateKey((now ?? DateTime.now()).toLocal());
    final userId = _activeUserId ?? 'local';
    final pool = ExerciseType.implemented;
    final picks = GamificationEngine.pickDailyMix(
      userId: userId,
      localDateKey: dateKey,
      pool: pool,
    );
    final completedToday = _sessions
        .where((s) => s.isValid && s.sessionLocalDate == dateKey)
        .map((s) => s.type)
        .toSet();
    final claimed = _dailyMixClaims.containsKey(dateKey);

    return DailyMixStatus(
      dateKey: dateKey,
      isUnlocked: picks.length == 3,
      picks: picks,
      completedToday: completedToday,
      bonusClaimed: claimed,
    );
  }

  /// Charge la progression locale de l'utilisateur courant, puis tente un sync cloud.
  Future<void> ensureLoadedForUser(
    String userId, {
    int floorLevel = 1,
    bool forceSync = false,
  }) async {
    if (_activeUserId == userId && _progress != null && !forceSync) {
      return;
    }

    _activeUserId = userId;
    _isLoading = true;
    notifyListeners();

    _soundEnabled = await _repository.loadSoundEnabled();
    _sessions = await _repository.loadLocalSessions(userId);
    _dailyMixClaims = await _repository.loadDailyMixClaims(userId);
    _progress =
        await _repository.loadLocalProgress(userId, floorLevel: floorLevel);
    final pendingIds = await _repository.loadPendingSessionIds(userId);
    final pendingMix = await _repository.loadPendingDailyMixDates(userId);
    _pendingSyncCount = pendingIds.length + pendingMix.length;

    _ghostCache.clear();
    for (final t in ExerciseType.values) {
      final diff = _progress!.difficultyFor(t);
      final ghost = await _repository.loadGhost(userId, t, diff);
      if (ghost != null) {
        _ghostCache['${t.key}_$diff'] = ghost;
      }
    }

    _isLoading = false;
    notifyListeners();

    _runBackgroundSync(userId, floorLevel: floorLevel);
  }

  Future<void> refreshFromCloud({int floorLevel = 1}) async {
    final userId = _activeUserId;
    if (userId == null) return;
    await _runBackgroundSync(userId, floorLevel: floorLevel);
  }

  Future<void> _runBackgroundSync(
    String userId, {
    required int floorLevel,
  }) async {
    if (_isSyncing) return;
    _isSyncing = true;
    notifyListeners();

    final synced = await _repository.syncWithSupabase(
      userId: userId,
      localSessions: _sessions,
      localBadges: _progress?.unlockedBadgeIds ?? const {},
      localDailyMixClaims: _dailyMixClaims,
      floorLevel: floorLevel,
    );
    final pendingIds = await _repository.loadPendingSessionIds(userId);
    final pendingMix = await _repository.loadPendingDailyMixDates(userId);
    _pendingSyncCount = pendingIds.length + pendingMix.length;

    if (synced != null && _activeUserId == userId) {
      _progress = synced;
    }
    _isSyncing = false;
    notifyListeners();
  }

  Future<void> setSoundEnabled(bool enabled) async {
    _soundEnabled = enabled;
    await _repository.saveSoundEnabled(enabled);
    notifyListeners();
  }

  Future<bool> isSafetyAcknowledged(ExerciseType type) {
    return _repository.isSafetyAcknowledged(type);
  }

  Future<void> acknowledgeSafety(ExerciseType type) {
    return _repository.setSafetyAcknowledged(type);
  }

  GhostRun? ghostFor(ExerciseType type, int difficulty) {
    return _ghostCache['${type.key}_$difficulty'];
  }

  Future<GhostRun?> loadGhostFor(ExerciseType type, int difficulty) async {
    final userId = _activeUserId;
    if (userId == null) return null;
    final key = '${type.key}_$difficulty';
    final cached = _ghostCache[key];
    if (cached != null) return cached;
    final loaded = await _repository.loadGhost(userId, type, difficulty);
    if (loaded != null) {
      _ghostCache[key] = loaded;
    }
    return loaded;
  }

  /// Finalise une session d'exercice : calcule invalidation, étoiles, XP,
  /// séries locales, difficulté adaptative, fantôme, Daily Mix et badges, puis sync.
  Future<SessionOutcome> recordSession({
    required String userId,
    required ExerciseType type,
    required int difficulty,
    required DateTime startedAt,
    required int durationMs,
    required int expectedDurationMs,
    required int score,
    required int targetScore,
    required double primaryMetric,
    required int flaggedCheatCount,
    required int cheatDurationMs,
    required List<GhostPoint> checkpoints,
    required int currentUserLevel,
  }) async {
    await ensureLoadedForUser(userId, floorLevel: currentUserLevel);

    final prevProgress = _progress ??
        ExerciseProgress.empty(userId, initialLevel: currentUserLevel);
    final prevStats = prevProgress.statsFor(type);
    final prevLevel = [
      prevProgress.level,
      currentUserLevel,
    ].reduce((a, b) => a > b ? a : b);

    final invalidReason = GamificationEngine.evaluateInvalidReason(
      durationMs: durationMs,
      expectedDurationMs: expectedDurationMs,
      flaggedCheatCount: flaggedCheatCount,
      cheatDurationMs: cheatDurationMs,
    );
    final isValid = invalidReason == SessionInvalidReason.none;

    final stars = GamificationEngine.computeStars(
      score: score,
      targetScore: targetScore,
      isValid: isValid,
    );

    final prevGhost = await loadGhostFor(type, difficulty);
    final beatGhost =
        isValid && prevGhost != null && score > prevGhost.totalScore;
    final isPersonalBest = isValid && score > prevStats.bestScore;

    final localDateKey = formatLocalDateKey(startedAt.toLocal());
    final tentativeStreak = isValid
        ? GamificationEngine.recalculateStreaks([
            ..._sessions.where((s) => s.isValid).map((s) => s.sessionLocalDate),
            localDateKey,
          ]).currentStreak
        : prevProgress.currentStreak;

    final xpEarned = GamificationEngine.computeXpEarned(
      isValid: isValid,
      score: score,
      targetScore: targetScore,
      stars: stars,
      currentStreak: tentativeStreak,
      isPersonalBest: isPersonalBest,
      difficulty: difficulty,
    );

    final session = ExerciseSession(
      id: GamificationEngine.generateUuidV4(),
      userId: userId,
      type: type,
      difficulty: difficulty,
      startedAt: startedAt,
      sessionLocalDate: localDateKey,
      durationMs: durationMs > 0 ? durationMs : 1,
      score: score < 0 ? 0 : score,
      primaryMetric: primaryMetric,
      stars: stars,
      xpEarned: xpEarned,
      flaggedCheatCount: flaggedCheatCount,
      cheatDurationMs: cheatDurationMs,
      isValid: isValid,
      invalidReason: invalidReason,
      isPersonalBest: isPersonalBest,
      beatGhost: beatGhost,
      checkpoints: checkpoints,
    );

    _sessions = [session, ..._sessions];
    await _repository.saveLocalSessions(userId, _sessions);

    final pending = await _repository.loadPendingSessionIds(userId);
    pending.add(session.id);
    await _repository.savePendingSessionIds(userId, pending);

    // Vérifie si ce run complète le Daily Mix du jour
    bool dailyMixBonusAwarded = false;
    if (isValid && !_dailyMixClaims.containsKey(localDateKey)) {
      final mix = dailyMixForDate(startedAt);
      if (mix.isComplete) {
        _dailyMixClaims[localDateKey] = mix.picks.map((e) => e.key).toList();
        await _repository.saveDailyMixClaims(userId, _dailyMixClaims);
        final pendingMix = await _repository.loadPendingDailyMixDates(userId);
        pendingMix.add(localDateKey);
        await _repository.savePendingDailyMixDates(userId, pendingMix);
        dailyMixBonusAwarded = true;
      }
    }

    final pendingMixAfter = await _repository.loadPendingDailyMixDates(userId);
    _pendingSyncCount = pending.length + pendingMixAfter.length;

    // Recalcule la progression locale (sessions + bonus Daily Mix, jamais de baisse de niveau)
    ExerciseProgress updatedProgress =
        GamificationEngine.recomputeProgressFromSessions(
      userId: userId,
      allValidSessions: _sessions.where((s) => s.isValid).toList(),
      existingBadges: prevProgress.unlockedBadgeIds,
      floorLevel: prevLevel,
      dailyMixBonusXpTotal:
          _dailyMixClaims.length * GamificationEngine.dailyMixBonusXp,
    );

    if (isValid && (prevGhost == null || score > prevGhost.totalScore)) {
      final newGhost = GhostRun(
        type: type,
        difficulty: difficulty,
        totalScore: score,
        durationMs: session.durationMs,
        recordedAt: startedAt,
        points: checkpoints,
      );
      _ghostCache['${type.key}_$difficulty'] = newGhost;
      await _repository.saveGhostIfBetter(userId, newGhost);
    }

    final newBadgeIds = GamificationEngine.evaluateNewBadges(
      progress: updatedProgress,
      session: session,
      dailyMixJustCompleted: dailyMixBonusAwarded,
    );
    final newBadges = newBadgeIds
        .map(ExerciseBadgeCatalog.findById)
        .whereType<ExerciseBadge>()
        .toList();

    if (newBadgeIds.isNotEmpty) {
      updatedProgress = updatedProgress.copyWith(
        unlockedBadgeIds: {...updatedProgress.unlockedBadgeIds, ...newBadgeIds},
      );
    }

    _progress = updatedProgress;
    await _repository.saveLocalProgress(updatedProgress);

    final newStats = updatedProgress.statsFor(type);
    final diffChanged = newStats.currentDifficulty != prevStats.currentDifficulty;

    notifyListeners();

    _runBackgroundSync(userId, floorLevel: updatedProgress.level);

    return SessionOutcome(
      session: session,
      updatedProgress: updatedProgress,
      previousLevel: prevLevel,
      newLevel: updatedProgress.level,
      leveledUp: updatedProgress.level > prevLevel,
      newlyUnlockedBadges: newBadges,
      difficultyChangedFrom: diffChanged ? prevStats.currentDifficulty : null,
      difficultyChangedTo: diffChanged ? newStats.currentDifficulty : null,
      dailyMixBonusAwarded: dailyMixBonusAwarded,
      dailyMixBonusXp:
          dailyMixBonusAwarded ? GamificationEngine.dailyMixBonusXp : 0,
    );
  }
}
