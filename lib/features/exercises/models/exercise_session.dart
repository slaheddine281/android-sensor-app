import 'exercise_type.dart';
import 'ghost_run.dart';

/// Formate une [DateTime] en date locale ISO `YYYY-MM-DD`.
String formatLocalDateKey(DateTime dt) {
  final y = dt.year.toString().padLeft(4, '0');
  final m = dt.month.toString().padLeft(2, '0');
  final d = dt.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

/// Raison éventuelle d'invalidation d'une session complète.
enum SessionInvalidReason {
  none,
  tooManyShakes,
  tooMuchCheatTime,
  abortedTooEarly,
}

/// Enregistrement immuable d'une session d'exercice (journal local + Supabase).
class ExerciseSession {
  final String id;
  final String userId;
  final ExerciseType type;
  final int difficulty; // 1..5
  final DateTime startedAt;
  final String sessionLocalDate; // YYYY-MM-DD dans le fuseau local de l'utilisateur
  final int durationMs;
  final int score;
  final double primaryMetric; // Ex: % stabilité pour Guardian Balance
  final int stars; // 0..3
  final int xpEarned; // 0..250
  final int flaggedCheatCount;
  final int cheatDurationMs;
  final bool isValid;
  final SessionInvalidReason invalidReason;
  final bool isPersonalBest;
  final bool beatGhost;
  final List<GhostPoint> checkpoints;

  const ExerciseSession({
    required this.id,
    required this.userId,
    required this.type,
    required this.difficulty,
    required this.startedAt,
    required this.sessionLocalDate,
    required this.durationMs,
    required this.score,
    required this.primaryMetric,
    required this.stars,
    required this.xpEarned,
    this.flaggedCheatCount = 0,
    this.cheatDurationMs = 0,
    this.isValid = true,
    this.invalidReason = SessionInvalidReason.none,
    this.isPersonalBest = false,
    this.beatGhost = false,
    this.checkpoints = const [],
  });

  /// Payload exact pour la table Supabase `public.exercise_sessions`.
  Map<String, dynamic> toSupabaseMap() => {
        'id': id,
        'user_id': userId,
        'exercise_type': type.key,
        'difficulty': difficulty.clamp(1, 5),
        'started_at': startedAt.toUtc().toIso8601String(),
        'session_local_date': sessionLocalDate,
        'duration_ms': durationMs > 0 ? durationMs : 1,
        'score': score < 0 ? 0 : score,
        'primary_metric': primaryMetric,
        'stars': stars.clamp(0, 3),
        'xp_earned': xpEarned.clamp(0, 250),
        'flagged_cheat_count': flaggedCheatCount < 0 ? 0 : flaggedCheatCount,
        'cheat_duration_ms': cheatDurationMs < 0 ? 0 : cheatDurationMs,
        'is_valid': isValid,
      };

  Map<String, dynamic> toLocalMap() => {
        ...toSupabaseMap(),
        'invalid_reason': invalidReason.name,
        'is_personal_best': isPersonalBest,
        'beat_ghost': beatGhost,
        'checkpoints': checkpoints.map((p) => p.toMap()).toList(),
      };

  factory ExerciseSession.fromMap(Map<String, dynamic> map) {
    final startedAt =
        DateTime.tryParse((map['started_at'] ?? '').toString()) ??
            DateTime.now();
    final rawReason = (map['invalid_reason'] ?? 'none').toString();
    SessionInvalidReason reason = SessionInvalidReason.none;
    for (final r in SessionInvalidReason.values) {
      if (r.name == rawReason) {
        reason = r;
        break;
      }
    }
    final rawPoints = map['checkpoints'] as List? ?? const [];
    return ExerciseSession(
      id: (map['id'] ?? '').toString(),
      userId: (map['user_id'] ?? '').toString(),
      type: ExerciseType.fromKey((map['exercise_type'] ?? '').toString()),
      difficulty: (map['difficulty'] as num?)?.toInt() ?? 1,
      startedAt: startedAt,
      sessionLocalDate:
          (map['session_local_date'] ?? formatLocalDateKey(startedAt.toLocal()))
              .toString(),
      durationMs: (map['duration_ms'] as num?)?.toInt() ?? 1,
      score: (map['score'] as num?)?.toInt() ?? 0,
      primaryMetric: (map['primary_metric'] as num?)?.toDouble() ?? 0,
      stars: (map['stars'] as num?)?.toInt() ?? 0,
      xpEarned: (map['xp_earned'] as num?)?.toInt() ?? 0,
      flaggedCheatCount: (map['flagged_cheat_count'] as num?)?.toInt() ?? 0,
      cheatDurationMs: (map['cheat_duration_ms'] as num?)?.toInt() ?? 0,
      isValid: map['is_valid'] != false,
      invalidReason: reason,
      isPersonalBest: map['is_personal_best'] == true,
      beatGhost: map['beat_ghost'] == true,
      checkpoints: rawPoints
          .whereType<Map>()
          .map((e) => GhostPoint.fromMap(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}
