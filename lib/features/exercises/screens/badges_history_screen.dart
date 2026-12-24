import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../state/app_state_provider.dart';
import '../../../widgets/app_app_bar.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/empty_state.dart';
import '../exercises_scope.dart';
import '../models/exercise_badge.dart';
import '../models/exercise_progress.dart';

/// Écran présentant la collection de badges et l'historique des sessions.
class BadgesHistoryScreen extends StatelessWidget {
  const BadgesHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.auth.currentUser;
    final state = context.exercises;

    return Scaffold(
      backgroundColor: context.scaffoldBgColor,
      appBar: const AppAppBar(title: 'Badges & Historique'),
      body: ListenableBuilder(
        listenable: state,
        builder: (context, _) {
          final progress = state.progress ??
              ExerciseProgress.empty(user?.id ?? 'local');
          final sessions = state.sessions;

          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Badges (${progress.unlockedBadgeIds.length}/${ExerciseBadgeCatalog.all.length})',
                  style: AppTextStyles.titleMedium.copyWith(
                    color: context.textPrimaryColor,
                  ),
                ),
                const SizedBox(height: 12),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: ExerciseBadgeCatalog.all.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 1.25,
                  ),
                  itemBuilder: (context, idx) {
                    final badge = ExerciseBadgeCatalog.all[idx];
                    final unlocked =
                        progress.unlockedBadgeIds.contains(badge.id);

                    return Opacity(
                      opacity: unlocked ? 1.0 : 0.55,
                      child: AppCard(
                        padding: const EdgeInsets.all(12),
                        borderColor: unlocked
                            ? badge.color.withValues(alpha: 0.45)
                            : null,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: badge.color.withValues(
                                    alpha: unlocked ? 0.16 : 0.08),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                badge.icon,
                                size: 22,
                                color: unlocked
                                    ? badge.color
                                    : AppColors.textMuted,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              badge.titleFr,
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.labelLarge.copyWith(
                                fontSize: 13,
                                color: context.textPrimaryColor,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              badge.descriptionFr,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.bodySmall.copyWith(
                                fontSize: 10.5,
                                color: context.textSecondaryColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 24),
                Text(
                  'Sessions récentes',
                  style: AppTextStyles.titleMedium.copyWith(
                    color: context.textPrimaryColor,
                  ),
                ),
                const SizedBox(height: 12),
                if (sessions.isEmpty)
                  const EmptyState(
                    icon: Icons.history_rounded,
                    title: 'Aucune session enregistrée',
                    description:
                        'Lancez Guardian Balance pour démarrer votre progression et créer votre premier fantôme.',
                  )
                else
                  for (final s in sessions.take(20)) ...[
                    AppCard(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: (s.isValid
                                      ? s.type.accentColor
                                      : AppColors.error)
                                  .withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              s.isValid
                                  ? s.type.icon
                                  : Icons.warning_amber_rounded,
                              color: s.isValid
                                  ? s.type.accentColor
                                  : AppColors.error,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${s.type.title} · Niv. ${s.difficulty}',
                                  style: AppTextStyles.titleSmall.copyWith(
                                    color: context.textPrimaryColor,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  AppDateFormatter.formatWithTime(
                                      s.startedAt.toLocal()),
                                  style: AppTextStyles.bodySmall.copyWith(
                                    color: context.textSecondaryColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                s.isValid ? '${s.score} pts' : 'Invalide',
                                style: AppTextStyles.labelLarge.copyWith(
                                  fontSize: 13,
                                  color: s.isValid
                                      ? context.textPrimaryColor
                                      : AppColors.error,
                                ),
                              ),
                              Text(
                                s.isValid ? '+${s.xpEarned} XP' : '0 XP',
                                style: AppTextStyles.labelSmall.copyWith(
                                  color: s.isValid
                                      ? AppColors.secondary
                                      : AppColors.error,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
              ],
            ),
          );
        },
      ),
    );
  }
}
