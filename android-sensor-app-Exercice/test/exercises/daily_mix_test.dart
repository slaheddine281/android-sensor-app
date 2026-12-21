import 'package:flutter_test/flutter_test.dart';
import 'package:stepquest/features/exercises/gamification/gamification_engine.dart';
import 'package:stepquest/features/exercises/models/exercise_badge.dart';
import 'package:stepquest/features/exercises/models/exercise_progress.dart';
import 'package:stepquest/features/exercises/models/exercise_session.dart';
import 'package:stepquest/features/exercises/models/exercise_type.dart';

void main() {
  group('Daily Mix', () {
    test('returns empty list when fewer than 3 exercises are implemented', () {
      final picks = GamificationEngine.pickDailyMix(
        userId: 'u1',
        localDateKey: '2026-12-21',
        pool: const [ExerciseType.guardianBalance, ExerciseType.squatTower],
      );
      expect(picks, isEmpty);
    });

    test('picks 3 distinct exercises deterministically per user and day', () {
      final pool = ExerciseType.values;
      final a1 = GamificationEngine.pickDailyMix(
        userId: 'u1',
        localDateKey: '2026-12-21',
        pool: pool,
      );
      final a2 = GamificationEngine.pickDailyMix(
        userId: 'u1',
        localDateKey: '2026-12-21',
        pool: pool,
      );
      final nextDay = GamificationEngine.pickDailyMix(
        userId: 'u1',
        localDateKey: '2026-12-22',
        pool: pool,
      );

      expect(a1.length, 3);
      expect(a1.toSet().length, 3);
      expect(a1, a2);
      // Should be a valid subset of pool
      expect(nextDay.length, 3);
      expect(nextDay.toSet().length, 3);
    });

    test('daily mix bonus XP contributes to totalXp and unlocks badge', () {
      final progress = GamificationEngine.recomputeProgressFromSessions(
        userId: 'u1',
        allValidSessions: const [],
        existingBadges: const {},
        floorLevel: 1,
        dailyMixBonusXpTotal: GamificationEngine.dailyMixBonusXp,
      );
      expect(progress.totalXp, 75);

      final session = ExerciseSession(
        id: GamificationEngine.generateUuidV4(),
        userId: 'u1',
        type: ExerciseType.squatTower,
        difficulty: 1,
        startedAt: DateTime(2026, 12, 21),
        sessionLocalDate: '2026-12-21',
        durationMs: 45000,
        score: 450,
        primaryMetric: 9,
        stars: 3,
        xpEarned: 120,
      );
      final badges = GamificationEngine.evaluateNewBadges(
        progress: progress,
        session: session,
        dailyMixJustCompleted: true,
      );
      expect(badges, contains(ExerciseBadgeCatalog.architect));
      expect(badges, contains(ExerciseBadgeCatalog.dailyMixHero));
    });

    test('allRounder unlocks at 4 distinct exercises', () {
      final stats = <ExerciseType, ExerciseStats>{
        for (final t in ExerciseType.values)
          t: ExerciseStats(
            type: t,
            sessionsCount: (t == ExerciseType.guardianBalance ||
                    t == ExerciseType.squatTower ||
                    t == ExerciseType.sitUpRocket ||
                    t == ExerciseType.jumpingJacks)
                ? 1
                : 0,
          ),
      };
      final progress = ExerciseProgress(
        userId: 'u1',
        totalSessions: 4,
        statsByExercise: stats,
      );
      final session = ExerciseSession(
        id: GamificationEngine.generateUuidV4(),
        userId: 'u1',
        type: ExerciseType.jumpingJacks,
        difficulty: 1,
        startedAt: DateTime(2026, 12, 21),
        sessionLocalDate: '2026-12-21',
        durationMs: 45000,
        score: 500,
        primaryMetric: 30,
        stars: 2,
        xpEarned: 90,
      );
      final badges = GamificationEngine.evaluateNewBadges(
        progress: progress,
        session: session,
      );
      expect(badges, contains(ExerciseBadgeCatalog.allRounder));
      expect(badges, isNot(contains(ExerciseBadgeCatalog.completionist)));
    });
  });
}
