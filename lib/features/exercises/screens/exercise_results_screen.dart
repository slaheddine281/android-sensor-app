import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/app_theme.dart';
import '../../../widgets/app_app_bar.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/metric_card.dart';
import '../gamification/gamification_engine.dart';
import '../models/exercise_session.dart';
import '../models/ghost_run.dart';
import 'exercise_play_screen.dart';

/// Écran de résultats : étoiles, XP, montée de niveau, badges, fantôme et rejouer.
class ExerciseResultsScreen extends StatelessWidget {
  final SessionOutcome outcome;
  final int targetScore;
  final GhostRun? ghost;

  const ExerciseResultsScreen({
    super.key,
    required this.outcome,
    required this.targetScore,
    this.ghost,
  });

  String _invalidReasonText(SessionInvalidReason reason) {
    switch (reason) {
      case SessionInvalidReason.tooManyShakes:
        return 'Trop de secousses brusques détectées (5 ou plus). Cette session ne rapporte pas d\'XP.';
      case SessionInvalidReason.tooMuchCheatTime:
        return 'Le temps de pénalité a dépassé 30 % de la durée. Essaie des mouvements plus fluides.';
      case SessionInvalidReason.abortedTooEarly:
        return 'Session arrêtée trop tôt (moins de 50 % de la durée).';
      case SessionInvalidReason.none:
        return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = outcome.session;
    final progress = outcome.updatedProgress;
    final isValid = session.isValid;

    return Scaffold(
      backgroundColor: context.scaffoldBgColor,
      appBar: AppAppBar(
        title: isValid ? 'Session terminée' : 'Session invalidée',
        showBackButton: false,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            children: [
              // Carte principale Étoiles + Score
              AppCard(
                padding: const EdgeInsets.all(22),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(3, (i) {
                        final earned = i < session.stars;
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: Icon(
                            earned
                                ? Icons.star_rounded
                                : Icons.star_outline_rounded,
                            size: 46,
                            color: earned
                                ? AppColors.tertiary
                                : AppColors.textMuted,
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      isValid ? '${session.score} pts' : '0 XP attribué',
                      style: AppTextStyles.displayLarge.copyWith(
                        color: isValid
                            ? context.textPrimaryColor
                            : AppColors.error,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isValid
                          ? 'Objectif : $targetScore pts · ${session.type.metricLabelFr} : ${session.primaryMetric.round()}${session.type.metricUnitFr}'
                          : _invalidReasonText(session.invalidReason),
                      textAlign: TextAlign.center,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: context.textSecondaryColor,
                      ),
                    ),
                    if (isValid && (session.isPersonalBest || session.beatGhost)) ...[
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        alignment: WrapAlignment.center,
                        children: [
                          if (session.isPersonalBest)
                            _buildTag(
                              'Nouveau record !',
                              AppColors.secondary,
                              Icons.emoji_events_rounded,
                            ),
                          if (session.beatGhost)
                            _buildTag(
                              'Fantôme battu !',
                              AppColors.tertiary,
                              Icons.auto_awesome_rounded,
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // KPIs XP & Série
              Row(
                children: [
                  Expanded(
                    child: MetricCard(
                      label: 'XP gagnée',
                      value: '+${session.xpEarned}',
                      valueColor: AppColors.primary,
                      icon: Icons.bolt_rounded,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: MetricCard(
                      label: 'Série',
                      value: '${progress.currentStreak}',
                      subtitle: 'j',
                      valueColor: AppColors.tertiary,
                      icon: Icons.local_fire_department_rounded,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              if (outcome.coinsEarned > 0) ...[
                MetricCard(
                  label: 'Coins gagnés',
                  value: '+${outcome.coinsEarned}',
                  valueColor: AppColors.secondary,
                  icon: Icons.monetization_on_outlined,
                ),
                const SizedBox(height: 12),
              ],

              if (outcome.dailyMixBonusAwarded) ...[
                const SizedBox(height: 10),
                AppCard(
                  padding: const EdgeInsets.all(14),
                  borderColor: AppColors.tertiary.withValues(alpha: 0.55),
                  child: Row(
                    children: [
                      const Icon(Icons.shuffle_rounded,
                          color: AppColors.tertiary, size: 26),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Daily Mix complété (3/3) ! +${outcome.dailyMixBonusXp} XP bonus ajoutés.',
                          style: AppTextStyles.titleSmall.copyWith(
                            color: context.textPrimaryColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              if (outcome.leveledUp)
                AppCard(
                  padding: const EdgeInsets.all(14),
                  borderColor: AppColors.secondary.withValues(alpha: 0.5),
                  child: Row(
                    children: [
                      const Icon(Icons.trending_up_rounded,
                          color: AppColors.secondary, size: 28),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Niveau supérieur ! Vous passez du niveau ${outcome.previousLevel} au niveau ${outcome.newLevel}.',
                          style: AppTextStyles.titleSmall.copyWith(
                            color: context.textPrimaryColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              if (outcome.difficultyChangedFrom != null &&
                  outcome.difficultyChangedTo != null) ...[
                const SizedBox(height: 10),
                AppCard(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      const Icon(Icons.tune_rounded,
                          color: AppColors.primaryLight, size: 24),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          outcome.difficultyChangedTo! >
                                  outcome.difficultyChangedFrom!
                              ? 'Difficulté adaptative augmentée : niv. ${outcome.difficultyChangedFrom} → ${outcome.difficultyChangedTo}'
                              : 'Difficulté ajustée : niv. ${outcome.difficultyChangedFrom} → ${outcome.difficultyChangedTo}',
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: context.textPrimaryColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              if (ghost != null && isValid) ...[
                const SizedBox(height: 10),
                AppCard(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Comparaison fantôme',
                        style: AppTextStyles.titleSmall.copyWith(
                          color: context.textPrimaryColor,
                        ),
                      ),
                      Text(
                        '${session.score >= ghost!.totalScore ? '+' : ''}${session.score - ghost!.totalScore} pts',
                        style: AppTextStyles.titleSmall.copyWith(
                          color: session.score >= ghost!.totalScore
                              ? AppColors.secondary
                              : AppColors.tertiary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              if (outcome.newlyUnlockedBadges.isNotEmpty) ...[
                const SizedBox(height: 14),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Nouveaux badges débloqués',
                    style: AppTextStyles.titleSmall.copyWith(
                      color: context.textPrimaryColor,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                for (final badge in outcome.newlyUnlockedBadges) ...[
                  AppCard(
                    padding: const EdgeInsets.all(12),
                    borderColor: badge.color.withValues(alpha: 0.45),
                    child: Row(
                      children: [
                        Icon(badge.icon, color: badge.color, size: 26),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                badge.titleFr,
                                style: AppTextStyles.titleSmall.copyWith(
                                  color: context.textPrimaryColor,
                                ),
                              ),
                              Text(
                                badge.descriptionFr,
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: context.textSecondaryColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ],

              const SizedBox(height: 22),
              AppButton(
                label: 'Rejouer',
                icon: Icons.replay_rounded,
                onPressed: () {
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(
                      builder: (_) => ExercisePlayScreen(
                        type: session.type,
                        difficulty: progress.difficultyFor(session.type),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 10),
              AppButton.secondary(
                label: 'Terminer',
                onPressed: () => Navigator.of(context).pop(),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTag(String label, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: AppTextStyles.labelSmall.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}
