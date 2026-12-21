import 'exercise_type.dart';

/// Statistiques et difficulté adaptative pour un exercice donné.
class ExerciseStats {
  final ExerciseType type;
  final int currentDifficulty; // 1..5
  final int consecutiveThreeStars;
  final int consecutiveLowStars;
  final int bestScore;
  final int bestStars; // 0..3
  final int sessionsCount;

  const ExerciseStats({
    required this.type,
    this.currentDifficulty = 1,
    this.consecutiveThreeStars = 0,
    this.consecutiveLowStars = 0,
    this.bestScore = 0,
    this.bestStars = 0,
    this.sessionsCount = 0,
  });

  ExerciseStats copyWith({
    int? currentDifficulty,
    int? consecutiveThreeStars,
    int? consecutiveLowStars,
    int? bestScore,
    int? bestStars,
    int? sessionsCount,
  }) {
    return ExerciseStats(
      type: type,
      currentDifficulty: currentDifficulty ?? this.currentDifficulty,
      consecutiveThreeStars:
          consecutiveThreeStars ?? this.consecutiveThreeStars,
      consecutiveLowStars: consecutiveLowStars ?? this.consecutiveLowStars,
      bestScore: bestScore ?? this.bestScore,
      bestStars: bestStars ?? this.bestStars,
      sessionsCount: sessionsCount ?? this.sessionsCount,
    );
  }

  Map<String, dynamic> toMap() => {
        'exercise_type': type.key,
        'current_difficulty': currentDifficulty,
        'consecutive_three_stars': consecutiveThreeStars,
        'consecutive_low_stars': consecutiveLowStars,
        'best_score': bestScore,
        'best_stars': bestStars,
        'sessions_count': sessionsCount,
      };

  factory ExerciseStats.fromMap(Map<String, dynamic> map) {
    return ExerciseStats(
      type: ExerciseType.fromKey((map['exercise_type'] ?? '').toString()),
      currentDifficulty:
          ((map['current_difficulty'] as num?)?.toInt() ?? 1).clamp(1, 5),
      consecutiveThreeStars:
          (map['consecutive_three_stars'] as num?)?.toInt() ?? 0,
      consecutiveLowStars:
          (map['consecutive_low_stars'] as num?)?.toInt() ?? 0,
      bestScore: (map['best_score'] as num?)?.toInt() ?? 0,
      bestStars: ((map['best_stars'] as num?)?.toInt() ?? 0).clamp(0, 3),
      sessionsCount: (map['sessions_count'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Progression globale Exercices pour un utilisateur.
class ExerciseProgress {
  final String userId;
  final int totalXp;
  final int level;
  final int totalSessions;
  final int currentStreak;
  final int bestStreak;
  final String? lastActiveDate; // YYYY-MM-DD local
  final Set<String> unlockedBadgeIds;
  final Map<ExerciseType, ExerciseStats> statsByExercise;

  const ExerciseProgress({
    required this.userId,
    this.totalXp = 0,
    this.level = 1,
    this.totalSessions = 0,
    this.currentStreak = 0,
    this.bestStreak = 0,
    this.lastActiveDate,
    this.unlockedBadgeIds = const {},
    this.statsByExercise = const {},
  });

  factory ExerciseProgress.empty(String userId, {int initialLevel = 1}) {
    return ExerciseProgress(
      userId: userId,
      level: initialLevel < 1 ? 1 : initialLevel,
      statsByExercise: {
        for (final t in ExerciseType.values) t: ExerciseStats(type: t),
      },
    );
  }

  ExerciseStats statsFor(ExerciseType type) {
    return statsByExercise[type] ?? ExerciseStats(type: type);
  }

  int difficultyFor(ExerciseType type) => statsFor(type).currentDifficulty;

  ExerciseProgress copyWith({
    int? totalXp,
    int? level,
    int? totalSessions,
    int? currentStreak,
    int? bestStreak,
    String? lastActiveDate,
    Set<String>? unlockedBadgeIds,
    Map<ExerciseType, ExerciseStats>? statsByExercise,
  }) {
    return ExerciseProgress(
      userId: userId,
      totalXp: totalXp ?? this.totalXp,
      level: level ?? this.level,
      totalSessions: totalSessions ?? this.totalSessions,
      currentStreak: currentStreak ?? this.currentStreak,
      bestStreak: bestStreak ?? this.bestStreak,
      lastActiveDate: lastActiveDate ?? this.lastActiveDate,
      unlockedBadgeIds: unlockedBadgeIds ?? this.unlockedBadgeIds,
      statsByExercise: statsByExercise ?? this.statsByExercise,
    );
  }

  Map<String, dynamic> toMap() => {
        'user_id': userId,
        'total_xp': totalXp,
        'level': level,
        'total_sessions': totalSessions,
        'current_streak': currentStreak,
        'best_streak': bestStreak,
        'last_active_date': lastActiveDate,
        'unlocked_badge_ids': unlockedBadgeIds.toList(),
        'stats_by_exercise': {
          for (final entry in statsByExercise.entries)
            entry.key.key: entry.value.toMap(),
        },
      };

  factory ExerciseProgress.fromMap(Map<String, dynamic> map) {
    final userId = (map['user_id'] ?? '').toString();
    final rawBadges = map['unlocked_badge_ids'] as List? ?? const [];
    final rawStats = map['stats_by_exercise'] as Map? ?? const {};
    final stats = <ExerciseType, ExerciseStats>{
      for (final t in ExerciseType.values) t: ExerciseStats(type: t),
    };
    rawStats.forEach((key, value) {
      if (value is Map) {
        final s = ExerciseStats.fromMap(Map<String, dynamic>.from(value));
        stats[s.type] = s;
      }
    });
    return ExerciseProgress(
      userId: userId,
      totalXp: (map['total_xp'] as num?)?.toInt() ?? 0,
      level: ((map['level'] as num?)?.toInt() ?? 1).clamp(1, 9999),
      totalSessions: (map['total_sessions'] as num?)?.toInt() ?? 0,
      currentStreak: (map['current_streak'] as num?)?.toInt() ?? 0,
      bestStreak: (map['best_streak'] as num?)?.toInt() ?? 0,
      lastActiveDate: map['last_active_date']?.toString(),
      unlockedBadgeIds:
          rawBadges.map((e) => e.toString()).where((e) => e.isNotEmpty).toSet(),
      statsByExercise: stats,
    );
  }
}
