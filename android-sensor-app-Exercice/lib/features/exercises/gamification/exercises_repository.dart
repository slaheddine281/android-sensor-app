import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/constants/supabase_constants.dart';
import '../models/exercise_progress.dart';
import '../models/exercise_session.dart';
import '../models/exercise_type.dart';
import '../models/ghost_run.dart';
import 'gamification_engine.dart';

/// Persistance hors-ligne d'abord (`shared_preferences`, isolée par `user.id`)
/// avec synchronisation idempotente vers Supabase (sans conflit XP/niveau).
class ExercisesRepository {
  static const String _prefix = 'stepquest.exercises.v1';
  static const int _maxLocalSessions = 100;

  static String _progressKey(String userId) => '$_prefix.$userId.progress';
  static String _sessionsKey(String userId) => '$_prefix.$userId.sessions';
  static String _pendingIdsKey(String userId) => '$_prefix.$userId.pending_ids';
  static String _dailyMixClaimsKey(String userId) =>
      '$_prefix.$userId.daily_mix_claims';
  static String _pendingDailyMixKey(String userId) =>
      '$_prefix.$userId.pending_daily_mix';
  static String _ghostKey(String userId, ExerciseType type, int difficulty) =>
      '$_prefix.$userId.ghost.${type.key}.$difficulty';
  static String get _soundKey => '$_prefix.sound_enabled';
  static String _safetyKey(ExerciseType type) =>
      '$_prefix.safety_ack.${type.key}';

  SupabaseClient? get _supabase => SupabaseConstants.client;

  Future<bool> loadSoundEnabled() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_soundKey) ?? true;
    } catch (_) {
      return true;
    }
  }

  Future<void> saveSoundEnabled(bool enabled) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_soundKey, enabled);
    } catch (_) {}
  }

  Future<bool> isSafetyAcknowledged(ExerciseType type) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_safetyKey(type)) ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> setSafetyAcknowledged(ExerciseType type) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_safetyKey(type), true);
    } catch (_) {}
  }

  Future<Map<String, List<String>>> loadDailyMixClaims(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_dailyMixClaimsKey(userId));
      if (raw == null || raw.trim().isEmpty) return {};
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return {};
      final result = <String, List<String>>{};
      decoded.forEach((k, v) {
        if (v is List) {
          result[k.toString()] = v.map((e) => e.toString()).toList();
        }
      });
      return result;
    } catch (_) {
      return {};
    }
  }

  Future<void> saveDailyMixClaims(
    String userId,
    Map<String, List<String>> claims,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_dailyMixClaimsKey(userId), jsonEncode(claims));
    } catch (_) {}
  }

  Future<Set<String>> loadPendingDailyMixDates(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getStringList(_pendingDailyMixKey(userId))?.toSet() ?? {};
    } catch (_) {
      return {};
    }
  }

  Future<void> savePendingDailyMixDates(
    String userId,
    Set<String> dates,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_pendingDailyMixKey(userId), dates.toList());
    } catch (_) {}
  }

  Future<ExerciseProgress> loadLocalProgress(
    String userId, {
    int floorLevel = 1,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_progressKey(userId));
      if (raw != null && raw.trim().isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          final loaded =
              ExerciseProgress.fromMap(Map<String, dynamic>.from(decoded));
          if (loaded.level < floorLevel) {
            return loaded.copyWith(level: floorLevel);
          }
          return loaded;
        }
      }
    } catch (e) {
      debugPrint('loadLocalProgress error: $e');
    }
    return ExerciseProgress.empty(userId, initialLevel: floorLevel);
  }

  Future<void> saveLocalProgress(ExerciseProgress progress) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _progressKey(progress.userId),
        jsonEncode(progress.toMap()),
      );
    } catch (e) {
      debugPrint('saveLocalProgress error: $e');
    }
  }

  Future<List<ExerciseSession>> loadLocalSessions(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_sessionsKey(userId));
      if (raw == null || raw.trim().isEmpty) return [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return decoded
          .whereType<Map>()
          .map((e) => ExerciseSession.fromMap(Map<String, dynamic>.from(e)))
          .toList();
    } catch (e) {
      debugPrint('loadLocalSessions error: $e');
      return [];
    }
  }

  Future<void> saveLocalSessions(
    String userId,
    List<ExerciseSession> sessions,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final trimmed = sessions.length > _maxLocalSessions
          ? sessions.sublist(0, _maxLocalSessions)
          : sessions;
      await prefs.setString(
        _sessionsKey(userId),
        jsonEncode(trimmed.map((s) => s.toLocalMap()).toList()),
      );
    } catch (e) {
      debugPrint('saveLocalSessions error: $e');
    }
  }

  Future<Set<String>> loadPendingSessionIds(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList(_pendingIdsKey(userId));
      return list?.toSet() ?? <String>{};
    } catch (_) {
      return <String>{};
    }
  }

  Future<void> savePendingSessionIds(String userId, Set<String> ids) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_pendingIdsKey(userId), ids.toList());
    } catch (_) {}
  }

  Future<GhostRun?> loadGhost(
    String userId,
    ExerciseType type,
    int difficulty,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_ghostKey(userId, type, difficulty));
      if (raw == null || raw.trim().isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return GhostRun.fromMap(Map<String, dynamic>.from(decoded));
      }
    } catch (e) {
      debugPrint('loadGhost error: $e');
    }
    return null;
  }

  Future<void> saveGhostIfBetter(String userId, GhostRun candidate) async {
    final existing =
        await loadGhost(userId, candidate.type, candidate.difficulty);
    if (existing != null && candidate.totalScore <= existing.totalScore) {
      return;
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _ghostKey(userId, candidate.type, candidate.difficulty),
        jsonEncode(candidate.toMap()),
      );
    } catch (e) {
      debugPrint('saveGhostIfBetter error: $e');
    }
  }

  /// Synchronise la file d'attente hors-ligne vers Supabase (idempotent),
  /// réclame les bonus Daily Mix en attente, fusionne les badges via RPC,
  /// met à jour le fantôme de façon monotone, puis recharge les totaux serveur.
  Future<ExerciseProgress?> syncWithSupabase({
    required String userId,
    required List<ExerciseSession> localSessions,
    required Set<String> localBadges,
    required Map<String, List<String>> localDailyMixClaims,
    required int floorLevel,
  }) async {
    final sb = _supabase;
    if (sb == null || sb.auth.currentSession == null) return null;

    try {
      final pendingIds = await loadPendingSessionIds(userId);
      final remainingPending = Set<String>.from(pendingIds);

      for (final session in localSessions) {
        if (!pendingIds.contains(session.id)) continue;
        try {
          await sb
              .from('exercise_sessions')
              .upsert(
                session.toSupabaseMap(),
                onConflict: 'id',
                ignoreDuplicates: true,
              )
              .timeout(const Duration(seconds: 6));

          if (session.isValid && session.checkpoints.isNotEmpty) {
            try {
              await sb.rpc('upsert_best_ghost', params: {
                'p_exercise_type': session.type.key,
                'p_difficulty': session.difficulty,
                'p_total_score': session.score,
                'p_duration_ms': session.durationMs,
                'p_checkpoints':
                    session.checkpoints.map((p) => p.toMap()).toList(),
              });
            } catch (ghostErr) {
              debugPrint('upsert_best_ghost error: $ghostErr');
            }
          }
          remainingPending.remove(session.id);
        } catch (e) {
          debugPrint('sync session ${session.id} error: $e');
        }
      }
      await savePendingSessionIds(userId, remainingPending);

      // Synchronise les bonus Daily Mix en attente (idempotent via RPC)
      final pendingMixDates = await loadPendingDailyMixDates(userId);
      final remainingMixDates = Set<String>.from(pendingMixDates);
      for (final dateKey in pendingMixDates) {
        final types = localDailyMixClaims[dateKey];
        if (types == null || types.length != 3) {
          remainingMixDates.remove(dateKey);
          continue;
        }
        try {
          await sb.rpc('claim_daily_mix_bonus', params: {
            'p_mix_date': dateKey,
            'p_exercise_types': types,
          });
          remainingMixDates.remove(dateKey);
        } catch (e) {
          debugPrint('claim_daily_mix_bonus error: $e');
        }
      }
      await savePendingDailyMixDates(userId, remainingMixDates);

      // Fusion atomique des badges débloqués
      Set<String> mergedBadges = Set<String>.from(localBadges);
      if (localBadges.isNotEmpty) {
        try {
          final rpcResult = await sb.rpc(
            'merge_unlocked_badges',
            params: {'p_badge_ids': localBadges.toList()},
          );
          if (rpcResult is List) {
            mergedBadges = rpcResult.map((e) => e.toString()).toSet();
          }
        } catch (e) {
          debugPrint('merge_unlocked_badges error: $e');
        }
      }

      // Lecture des totaux autoritaires du serveur
      final progressRow = await sb
          .from('exercise_progress')
          .select()
          .eq('user_id', userId)
          .maybeSingle();
      if (progressRow == null) return null;

      final statsRows = await sb
          .from('exercise_stats')
          .select()
          .eq('user_id', userId);

      final statsMap = <ExerciseType, ExerciseStats>{
        for (final t in ExerciseType.values) t: ExerciseStats(type: t),
      };
      for (final row in statsRows) {
        final s = ExerciseStats.fromMap(Map<String, dynamic>.from(row));
        statsMap[s.type] = s;
      }

      final serverBadges = (progressRow['unlocked_badge_ids'] as List? ?? const [])
          .map((e) => e.toString())
          .toSet();

      final serverXp = (progressRow['total_xp'] as num?)?.toInt() ?? 0;
      final serverLevel = (progressRow['level'] as num?)?.toInt() ?? 1;
      final pendingSessionXp = localSessions
          .where((s) => remainingPending.contains(s.id) && s.isValid)
          .fold<int>(0, (sum, s) => sum + s.xpEarned);
      final pendingMixXp =
          remainingMixDates.length * GamificationEngine.dailyMixBonusXp;

      final effectiveXp = serverXp + pendingSessionXp + pendingMixXp;
      final effectiveLevel = [
        floorLevel,
        serverLevel,
        GamificationEngine.computeLevelFromXp(effectiveXp),
      ].reduce((a, b) => a > b ? a : b);

      final merged = ExerciseProgress(
        userId: userId,
        totalXp: effectiveXp,
        level: effectiveLevel,
        totalSessions: ((progressRow['total_sessions'] as num?)?.toInt() ?? 0) +
            remainingPending.length,
        currentStreak: (progressRow['current_streak'] as num?)?.toInt() ?? 0,
        bestStreak: (progressRow['best_streak'] as num?)?.toInt() ?? 0,
        lastActiveDate: progressRow['last_active_date']?.toString(),
        unlockedBadgeIds: {...serverBadges, ...mergedBadges},
        statsByExercise: statsMap,
      );

      await saveLocalProgress(merged);
      return merged;
    } catch (e) {
      debugPrint('syncWithSupabase skipped (offline/schema not yet applied): $e');
      return null;
    }
  }
}
