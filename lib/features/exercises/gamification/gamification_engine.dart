import 'dart:math' as math;
import '../models/exercise_badge.dart';
import '../models/exercise_progress.dart';
import '../models/exercise_session.dart';
import '../models/exercise_type.dart';

/// Résultat du recalcul des séries depuis toutes les dates locales.
class StreakSummary {
  final int currentStreak;
  final int bestStreak;
  final String? lastActiveDate;

  const StreakSummary({
    required this.currentStreak,
    required this.bestStreak,
    required this.lastActiveDate,
  });
}

/// Instantané du Daily Mix pour la date locale courante.
class DailyMixStatus {
  final String dateKey;
  final bool isUnlocked; // vrai dès que >= 3 exercices sont implémentés
  final List<ExerciseType> picks; // 3 exercices distincts si débloqué
  final Set<ExerciseType> completedToday;
  final bool bonusClaimed;
  final int bonusXp;

  const DailyMixStatus({
    required this.dateKey,
    required this.isUnlocked,
    required this.picks,
    required this.completedToday,
    required this.bonusClaimed,
    this.bonusXp = GamificationEngine.dailyMixBonusXp,
  });

  int get completedCount =>
      picks.where((p) => completedToday.contains(p)).length;

  bool get isComplete => isUnlocked && picks.length == 3 && completedCount == 3;
}

/// Résultat de l'application d'une session terminée sur la progression.
class SessionOutcome {
  final ExerciseSession session;
  final ExerciseProgress updatedProgress;
  final int previousLevel;
  final int newLevel;
  final bool leveledUp;
  final List<ExerciseBadge> newlyUnlockedBadges;
  final int? difficultyChangedFrom;
  final int? difficultyChangedTo;
  final bool dailyMixBonusAwarded;
  final int dailyMixBonusXp;
  final int coinsEarned;

  const SessionOutcome({
    required this.session,
    required this.updatedProgress,
    required this.previousLevel,
    required this.newLevel,
    required this.leveledUp,
    required this.newlyUnlockedBadges,
    this.difficultyChangedFrom,
    this.difficultyChangedTo,
    this.dailyMixBonusAwarded = false,
    this.dailyMixBonusXp = 0,
    this.coinsEarned = 0,
  });
}

/// Moteur pur de règles de gamification (sans dépendance Flutter/IO).
/// Parfaitement aligné avec les triggers/RPC PostgreSQL dans `supabase_exercises_schema.sql`.
class GamificationEngine {
  GamificationEngine._();

  static const int maxXpPerSession = 250;
  static const int dailyMixBonusXp = 75;
  static const int maxCheatEventsBeforeInvalid = 5;
  static const double maxCheatTimeFraction = 0.30;
  static const double minCompletionFraction = 0.50;

  /// Génère un UUID v4 RFC4122 (compatible colonne PostgreSQL UUID).
  static String generateUuidV4([math.Random? random]) {
    final r = random ?? math.Random.secure();
    final bytes = List<int>.generate(16, (_) => r.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40; // version 4
    bytes[8] = (bytes[8] & 0x3f) | 0x80; // variant 10xx
    String hex(int b) => b.toRadixString(16).padLeft(2, '0');
    return '${hex(bytes[0])}${hex(bytes[1])}${hex(bytes[2])}${hex(bytes[3])}-'
        '${hex(bytes[4])}${hex(bytes[5])}-'
        '${hex(bytes[6])}${hex(bytes[7])}-'
        '${hex(bytes[8])}${hex(bytes[9])}-'
        '${hex(bytes[10])}${hex(bytes[11])}${hex(bytes[12])}${hex(bytes[13])}${hex(bytes[14])}${hex(bytes[15])}';
  }

  /// Sélection déterministe de 3 exercices distincts pour un utilisateur et un jour local.
  /// Retourne une liste vide si [pool] contient moins de 3 exercices.
  static List<ExerciseType> pickDailyMix({
    required String userId,
    required String localDateKey,
    required List<ExerciseType> pool,
  }) {
    final unique = <ExerciseType>[];
    for (final t in pool) {
      if (!unique.contains(t)) unique.add(t);
    }
    if (unique.length < 3) return const [];

    // Hachage FNV-1a déterministe sur (userId | localDateKey)
    final seedInput = '$userId|$localDateKey';
    int hash = 0x811c9dc5;
    for (final unit in seedInput.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0x7fffffff;
    }

    final rng = math.Random(hash);
    final shuffled = List<ExerciseType>.from(unique);
    for (int i = shuffled.length - 1; i > 0; i--) {
      final j = rng.nextInt(i + 1);
      final tmp = shuffled[i];
      shuffled[i] = shuffled[j];
      shuffled[j] = tmp;
    }
    return shuffled.sublist(0, 3);
  }

  /// XP cumulée nécessaire pour atteindre [level] (L1=0, L2=100, L3=300, L4=600…).
  static int xpRequiredForLevel(int level) {
    if (level <= 1) return 0;
    return 100 * (level - 1) * level ~/ 2;
  }

  /// Niveau correspondant à [totalXp] (même formule que `compute_level_from_xp` SQL).
  static int computeLevelFromXp(int totalXp) {
    final safeXp = math.max(0, totalXp);
    final raw = (1.0 + math.sqrt(1.0 + 0.08 * safeXp)) / 2.0;
    return math.max(1, raw.floor());
  }

  /// Fraction de progression (0..1) vers le niveau suivant.
  static double levelProgressFraction(int totalXp, int currentLevel) {
    final startXp = xpRequiredForLevel(currentLevel);
    final nextXp = xpRequiredForLevel(currentLevel + 1);
    final span = nextXp - startXp;
    if (span <= 0) return 1.0;
    return ((totalXp - startXp) / span).clamp(0.0, 1.0);
  }

  /// Règle stricte d'invalidation d'une session complète :
  /// - Une secousse isolée applique uniquement une pénalité (score/multiplicateur).
  /// - La session entière devient invalide uniquement si :
  ///   1) durée réalisée < 50% de la durée attendue (abandon prématuré), OU
  ///   2) `flaggedCheatCount >= 5` secousses distinctes, OU
  ///   3) `cheatDurationMs > 30%` de la durée active.
  static SessionInvalidReason evaluateInvalidReason({
    required int durationMs,
    required int expectedDurationMs,
    required int flaggedCheatCount,
    required int cheatDurationMs,
  }) {
    if (expectedDurationMs > 0 &&
        durationMs < (expectedDurationMs * minCompletionFraction).round()) {
      return SessionInvalidReason.abortedTooEarly;
    }
    if (flaggedCheatCount >= maxCheatEventsBeforeInvalid) {
      return SessionInvalidReason.tooManyShakes;
    }
    if (durationMs > 0 &&
        cheatDurationMs > (durationMs * maxCheatTimeFraction).round()) {
      return SessionInvalidReason.tooMuchCheatTime;
    }
    return SessionInvalidReason.none;
  }

  /// Étoiles 0..3 selon le ratio `score / targetScore`.
  static int computeStars({
    required int score,
    required int targetScore,
    required bool isValid,
  }) {
    if (!isValid || targetScore <= 0) return 0;
    final ratio = score / targetScore;
    if (ratio >= 0.90) return 3;
    if (ratio >= 0.70) return 2;
    if (ratio >= 0.40) return 1;
    return 0;
  }

  /// XP gagnée (plafonnée strictement à `250`, `0` si session invalide).
  static int computeXpEarned({
    required bool isValid,
    required int score,
    required int targetScore,
    required int stars,
    required int currentStreak,
    required bool isPersonalBest,
    required int difficulty,
  }) {
    if (!isValid) return 0;
    const baseXp = 40;
    final ratio = targetScore > 0 ? (score / targetScore).clamp(0.0, 1.0) : 0.0;
    final perfBonus = (ratio * 60).round();
    final starBonus = stars.clamp(0, 3) * 15;
    final streakBonus = math.min(math.max(0, currentStreak) * 5, 30);
    final pbBonus = isPersonalBest ? 25 : 0;
    final diffBonus = (difficulty.clamp(1, 5) - 1) * 10;

    return (baseXp + perfBonus + starBonus + streakBonus + pbBonus + diffBonus)
        .clamp(0, maxXpPerSession);
  }

  /// Recalcule `currentStreak` et `bestStreak` à partir de TOUTES les dates locales
  /// distinctes (`YYYY-MM-DD`). Utilise `DateTime.utc` pour éviter tout bug d'heure d'été.
  static StreakSummary recalculateStreaks(Iterable<String> localDateKeys) {
    final parsed = <DateTime>{};
    for (final raw in localDateKeys) {
      final dt = _parseDateKeyUtc(raw);
      if (dt != null) parsed.add(dt);
    }
    if (parsed.isEmpty) {
      return const StreakSummary(
        currentStreak: 0,
        bestStreak: 0,
        lastActiveDate: null,
      );
    }

    final sorted = parsed.toList()..sort();
    int best = 0;
    int run = 0;
    DateTime? prev;

    for (final day in sorted) {
      if (prev == null) {
        run = 1;
      } else if (day.difference(prev).inDays == 1) {
        run++;
      } else {
        run = 1;
      }
      if (run > best) best = run;
      prev = day;
    }

    return StreakSummary(
      currentStreak: run,
      bestStreak: best,
      lastActiveDate: formatLocalDateKey(sorted.last),
    );
  }

  /// Applique une règle de difficulté adaptative sur les stats d'un exercice.
  static ExerciseStats applyAdaptiveDifficulty(
    ExerciseStats current, {
    required int score,
    required int stars,
  }) {
    int diff = current.currentDifficulty.clamp(1, 5);
    int c3 = current.consecutiveThreeStars;
    int cLow = current.consecutiveLowStars;

    if (stars == 3) {
      c3++;
      cLow = 0;
      if (c3 >= 2) {
        diff = math.min(5, diff + 1);
        c3 = 0;
      }
    } else if (stars <= 1) {
      cLow++;
      c3 = 0;
      if (cLow >= 2) {
        diff = math.max(1, diff - 1);
        cLow = 0;
      }
    } else {
      c3 = 0;
      cLow = 0;
    }

    return current.copyWith(
      currentDifficulty: diff,
      consecutiveThreeStars: c3,
      consecutiveLowStars: cLow,
      bestScore: math.max(current.bestScore, score),
      bestStars: math.max(current.bestStars, stars),
      sessionsCount: current.sessionsCount + 1,
    );
  }

  /// Évalue tous les nouveaux badges débloqués après une session valide.
  static List<String> evaluateNewBadges({
    required ExerciseProgress progress,
    required ExerciseSession session,
    bool dailyMixJustCompleted = false,
  }) {
    if (!session.isValid) return const [];
    final existing = progress.unlockedBadgeIds;
    final newly = <String>[];

    void unlock(String id) {
      if (!existing.contains(id) && !newly.contains(id)) {
        newly.add(id);
      }
    }

    if (progress.totalSessions >= 1) {
      unlock(ExerciseBadgeCatalog.firstStep);
    }
    if (session.type == ExerciseType.guardianBalance && session.stars == 3) {
      unlock(ExerciseBadgeCatalog.ironBalance);
    }
    if (session.type == ExerciseType.squatTower && session.stars == 3) {
      unlock(ExerciseBadgeCatalog.architect);
    }
    if (session.type == ExerciseType.sitUpRocket && session.stars == 3) {
      unlock(ExerciseBadgeCatalog.sitUpPilot);
    }
    if (session.type == ExerciseType.jumpingJacks && session.stars == 3) {
      unlock(ExerciseBadgeCatalog.jackStorm);
    }
    if (session.type == ExerciseType.freezeRun &&
        session.flaggedCheatCount == 0 &&
        session.primaryMetric == 0) {
      unlock(ExerciseBadgeCatalog.freezeMaster);
    }
    if (session.type == ExerciseType.slowMoMaster && session.stars == 3) {
      unlock(ExerciseBadgeCatalog.zenFlow);
    }
    if (session.type == ExerciseType.rhythmDance && session.stars == 3) {
      unlock(ExerciseBadgeCatalog.beatKeeper);
    }
    if ((session.type == ExerciseType.plankStatue ||
            session.type == ExerciseType.wallSit) &&
        session.stars == 3) {
      unlock(ExerciseBadgeCatalog.ironCore);
    }
    if (session.type == ExerciseType.simonSays && session.stars == 3) {
      unlock(ExerciseBadgeCatalog.memoryMaster);
    }
    if (session.type == ExerciseType.bossBattle && session.primaryMetric <= 0) {
      unlock(ExerciseBadgeCatalog.bossSlayer);
    }
    if (progress.currentStreak >= 3) {
      unlock(ExerciseBadgeCatalog.streak3);
    }
    if (progress.currentStreak >= 7) {
      unlock(ExerciseBadgeCatalog.streak7);
    }
    if (session.beatGhost) {
      unlock(ExerciseBadgeCatalog.ghostHunter);
    }
    if (dailyMixJustCompleted) {
      unlock(ExerciseBadgeCatalog.dailyMixHero);
    }
    final distinctTried = ExerciseType.values
        .where((t) => progress.statsFor(t).sessionsCount >= 1)
        .length;
    if (distinctTried >= 4) {
      unlock(ExerciseBadgeCatalog.allRounder);
    }
    if (distinctTried >= ExerciseType.values.length) {
      unlock(ExerciseBadgeCatalog.completionist);
    }
    if (progress.totalXp >= 1000) {
      unlock(ExerciseBadgeCatalog.century);
    }
    return newly;
  }

  /// Reconstruit la progression locale depuis toutes les sessions valides + bonus Daily Mix.
  /// Garantie : `level` ne diminue JAMAIS en dessous de [floorLevel].
  static ExerciseProgress recomputeProgressFromSessions({
    required String userId,
    required List<ExerciseSession> allValidSessions,
    required Set<String> existingBadges,
    required int floorLevel,
    int dailyMixBonusXpTotal = 0,
  }) {
    final sorted = allValidSessions.where((s) => s.isValid).toList()
      ..sort((a, b) => a.startedAt.compareTo(b.startedAt));

    final int sessionXp = sorted.fold<int>(0, (sum, s) => sum + s.xpEarned);
    final int safeMixXp = dailyMixBonusXpTotal > 0 ? dailyMixBonusXpTotal : 0;
    final int totalXp = sessionXp + safeMixXp;
    final int computedLevel = computeLevelFromXp(totalXp);
    final int safeLevel = math.max<int>(math.max<int>(1, floorLevel), computedLevel);

    final streaks = recalculateStreaks(sorted.map((s) => s.sessionLocalDate));

    final stats = <ExerciseType, ExerciseStats>{
      for (final t in ExerciseType.values) t: ExerciseStats(type: t),
    };
    for (final s in sorted) {
      stats[s.type] = applyAdaptiveDifficulty(
        stats[s.type]!,
        score: s.score,
        stars: s.stars,
      );
    }

    return ExerciseProgress(
      userId: userId,
      totalXp: totalXp,
      level: safeLevel,
      totalSessions: sorted.length,
      currentStreak: streaks.currentStreak,
      bestStreak: streaks.bestStreak,
      lastActiveDate: streaks.lastActiveDate,
      unlockedBadgeIds: Set<String>.from(existingBadges),
      statsByExercise: stats,
    );
  }

  static DateTime? _parseDateKeyUtc(String key) {
    final parts = key.split('-');
    if (parts.length != 3) return null;
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final d = int.tryParse(parts[2]);
    if (y == null || m == null || d == null) return null;
    return DateTime.utc(y, m, d);
  }
}
