import 'package:flutter_test/flutter_test.dart';
import 'package:stepquest/features/exercises/gamification/gamification_engine.dart';
import 'package:stepquest/features/exercises/models/exercise_badge.dart';
import 'package:stepquest/features/exercises/models/exercise_progress.dart';
import 'package:stepquest/features/exercises/models/exercise_session.dart';
import 'package:stepquest/features/exercises/models/exercise_type.dart';
import 'package:stepquest/features/exercises/models/ghost_run.dart';

void main() {
  group('GamificationEngine — XP & Levels', () {
    test('level curve matches SQL formula (L1=0, L2=100, L3=300, L4=600, L5=1000)', () {
      expect(GamificationEngine.computeLevelFromXp(0), 1);
      expect(GamificationEngine.computeLevelFromXp(99), 1);
      expect(GamificationEngine.computeLevelFromXp(100), 2);
      expect(GamificationEngine.computeLevelFromXp(299), 2);
      expect(GamificationEngine.computeLevelFromXp(300), 3);
      expect(GamificationEngine.computeLevelFromXp(600), 4);
      expect(GamificationEngine.computeLevelFromXp(1000), 5);
    });

    test('XP earned is capped at 250 and 0 for invalid runs', () {
      final capped = GamificationEngine.computeXpEarned(
        isValid: true,
        score: 1000,
        targetScore: 1000,
        stars: 3,
        currentStreak: 30,
        isPersonalBest: true,
        difficulty: 5,
      );
      expect(capped, 240);
      expect(capped, lessThanOrEqualTo(GamificationEngine.maxXpPerSession));

      final invalid = GamificationEngine.computeXpEarned(
        isValid: false,
        score: 1000,
        targetScore: 1000,
        stars: 3,
        currentStreak: 5,
        isPersonalBest: true,
        difficulty: 5,
      );
      expect(invalid, 0);
    });

    test('never lowers existing profile level during recomputation', () {
      final progress = GamificationEngine.recomputeProgressFromSessions(
        userId: 'u1',
        allValidSessions: const [],
        existingBadges: const {},
        floorLevel: 7,
      );
      expect(progress.level, 7);
    });
  });

  group('GamificationEngine — Streaks from all local dates', () {
    test('recalculates correctly when a late offline session fills a gap', () {
      // Days 10, 11, 13, 14 synced first => currentStreak = 2
      final before = GamificationEngine.recalculateStreaks([
        '2026-12-10',
        '2026-12-11',
        '2026-12-13',
        '2026-12-14',
      ]);
      expect(before.currentStreak, 2);
      expect(before.bestStreak, 2);

      // Late offline sync adds 2026-12-12 (out of order!) + duplicate day
      final after = GamificationEngine.recalculateStreaks([
        '2026-12-14',
        '2026-12-10',
        '2026-12-12',
        '2026-12-13',
        '2026-12-11',
        '2026-12-12',
      ]);
      expect(after.currentStreak, 5);
      expect(after.bestStreak, 5);
      expect(after.lastActiveDate, '2026-12-14');
    });
  });

  group('GamificationEngine — Invalidation Rules', () {
    test('single shake does NOT invalidate run', () {
      final reason = GamificationEngine.evaluateInvalidReason(
        durationMs: 30000,
        expectedDurationMs: 30000,
        flaggedCheatCount: 1,
        cheatDurationMs: 900,
      );
      expect(reason, SessionInvalidReason.none);
    });

    test('5 or more shakes invalidates run', () {
      final reason = GamificationEngine.evaluateInvalidReason(
        durationMs: 30000,
        expectedDurationMs: 30000,
        flaggedCheatCount: 5,
        cheatDurationMs: 4500,
      );
      expect(reason, SessionInvalidReason.tooManyShakes);
    });

    test('cheat duration over 30% invalidates run', () {
      final reason = GamificationEngine.evaluateInvalidReason(
        durationMs: 30000,
        expectedDurationMs: 30000,
        flaggedCheatCount: 3,
        cheatDurationMs: 9500,
      );
      expect(reason, SessionInvalidReason.tooMuchCheatTime);
    });

    test('completing less than 50% invalidates run', () {
      final reason = GamificationEngine.evaluateInvalidReason(
        durationMs: 12000,
        expectedDurationMs: 30000,
        flaggedCheatCount: 0,
        cheatDurationMs: 0,
      );
      expect(reason, SessionInvalidReason.abortedTooEarly);
    });
  });

  group('GamificationEngine — Adaptive Difficulty, Ghost & Badges', () {
    test('two consecutive 3-star runs increase difficulty, two low decrease', () {
      var stats = const ExerciseStats(type: ExerciseType.guardianBalance);
      stats = GamificationEngine.applyAdaptiveDifficulty(stats, score: 950, stars: 3);
      expect(stats.currentDifficulty, 1);
      stats = GamificationEngine.applyAdaptiveDifficulty(stats, score: 960, stars: 3);
      expect(stats.currentDifficulty, 2);

      stats = GamificationEngine.applyAdaptiveDifficulty(stats, score: 200, stars: 1);
      expect(stats.currentDifficulty, 2);
      stats = GamificationEngine.applyAdaptiveDifficulty(stats, score: 150, stars: 0);
      expect(stats.currentDifficulty, 1);
    });

    test('ghost interpolation returns expected score between checkpoints', () {
      final ghost = GhostRun(
        type: ExerciseType.guardianBalance,
        difficulty: 1,
        totalScore: 900,
        durationMs: 30000,
        recordedAt: DateTime(2026, 12, 21),
        points: const [
          GhostPoint(elapsedMs: 1000, score: 100),
          GhostPoint(elapsedMs: 3000, score: 300),
        ],
      );
      expect(ghost.scoreAt(500), 100);
      expect(ghost.scoreAt(2000), 200);
      expect(ghost.scoreAt(4000), 300);
    });

    test('unlocks firstStep, ironBalance, and ghostHunter badges', () {
      final session = ExerciseSession(
        id: GamificationEngine.generateUuidV4(),
        userId: 'u1',
        type: ExerciseType.guardianBalance,
        difficulty: 1,
        startedAt: DateTime(2026, 12, 21),
        sessionLocalDate: '2026-12-21',
        durationMs: 30000,
        score: 980,
        primaryMetric: 98,
        stars: 3,
        xpEarned: 150,
        beatGhost: true,
      );
      final progress = ExerciseProgress(
        userId: 'u1',
        totalXp: 150,
        level: 2,
        totalSessions: 1,
        currentStreak: 1,
        bestStreak: 1,
        statsByExercise: {
          ExerciseType.guardianBalance: const ExerciseStats(
            type: ExerciseType.guardianBalance,
            bestScore: 980,
            bestStars: 3,
            sessionsCount: 1,
          ),
        },
      );
      final badges = GamificationEngine.evaluateNewBadges(
        progress: progress,
        session: session,
      );
      expect(badges, contains(ExerciseBadgeCatalog.firstStep));
      expect(badges, contains(ExerciseBadgeCatalog.ironBalance));
      expect(badges, contains(ExerciseBadgeCatalog.ghostHunter));
    });

    test('generateUuidV4 produces valid RFC4122 v4 format', () {
      final id = GamificationEngine.generateUuidV4();
      final regex = RegExp(
        r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
      );
      expect(regex.hasMatch(id), isTrue);
    });
  });
}
