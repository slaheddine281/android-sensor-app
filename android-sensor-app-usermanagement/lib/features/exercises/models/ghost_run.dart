import 'exercise_type.dart';

/// Point compact d'une course fantôme : temps écoulé (ms) et score cumulé.
class GhostPoint {
  final int elapsedMs;
  final int score;

  const GhostPoint({
    required this.elapsedMs,
    required this.score,
  });

  Map<String, dynamic> toMap() => {
        't': elapsedMs,
        's': score,
      };

  factory GhostPoint.fromMap(Map<String, dynamic> map) {
    return GhostPoint(
      elapsedMs: (map['t'] as num?)?.toInt() ?? 0,
      score: (map['s'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Fantôme de la meilleure session pour un exercice et un niveau de difficulté.
class GhostRun {
  final ExerciseType type;
  final int difficulty;
  final int totalScore;
  final int durationMs;
  final DateTime recordedAt;
  final List<GhostPoint> points;

  const GhostRun({
    required this.type,
    required this.difficulty,
    required this.totalScore,
    required this.durationMs,
    required this.recordedAt,
    required this.points,
  });

  /// Score interpolé linéairement du fantôme à [elapsedMs].
  int scoreAt(int elapsedMs) {
    if (points.isEmpty) return 0;
    if (elapsedMs <= points.first.elapsedMs) return points.first.score;
    if (elapsedMs >= points.last.elapsedMs) return points.last.score;

    for (int i = 0; i < points.length - 1; i++) {
      final a = points[i];
      final b = points[i + 1];
      if (elapsedMs >= a.elapsedMs && elapsedMs <= b.elapsedMs) {
        final span = b.elapsedMs - a.elapsedMs;
        if (span <= 0) return b.score;
        final ratio = (elapsedMs - a.elapsedMs) / span;
        return (a.score + (b.score - a.score) * ratio).round();
      }
    }
    return points.last.score;
  }

  Map<String, dynamic> toMap() => {
        'exercise_type': type.key,
        'difficulty': difficulty,
        'total_score': totalScore,
        'duration_ms': durationMs,
        'recorded_at': recordedAt.toIso8601String(),
        'checkpoints': points.map((p) => p.toMap()).toList(),
      };

  factory GhostRun.fromMap(Map<String, dynamic> map) {
    final rawPoints = map['checkpoints'] as List? ?? const [];
    return GhostRun(
      type: ExerciseType.fromKey((map['exercise_type'] ?? '').toString()),
      difficulty: (map['difficulty'] as num?)?.toInt() ?? 1,
      totalScore: (map['total_score'] as num?)?.toInt() ?? 0,
      durationMs: (map['duration_ms'] as num?)?.toInt() ?? 0,
      recordedAt: DateTime.tryParse((map['recorded_at'] ?? '').toString()) ??
          DateTime.now(),
      points: rawPoints
          .whereType<Map>()
          .map((e) => GhostPoint.fromMap(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}
