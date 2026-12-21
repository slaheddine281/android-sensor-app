import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/app_theme.dart';
import '../../../widgets/app_card.dart';
import '../models/exercise_progress.dart';
import '../models/exercise_type.dart';

/// Carte d'exercice affichée dans `ExercisesHubScreen`, fidèle au style `AppCard`.
class ExerciseCard extends StatelessWidget {
  final ExerciseType type;
  final ExerciseStats stats;
  final VoidCallback? onTap;

  const ExerciseCard({
    super.key,
    required this.type,
    required this.stats,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final enabled = type.isImplemented;

    return Opacity(
      opacity: enabled ? 1.0 : 0.68,
      child: AppCard(
        onTap: enabled ? onTap : null,
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: type.accentColor.withValues(alpha: isDark ? 0.22 : 0.12),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: type.accentColor.withValues(alpha: 0.35),
                ),
              ),
              child: Icon(type.icon, color: type.accentColor, size: 28),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          type.title,
                          style: AppTextStyles.titleSmall.copyWith(
                            color: context.textPrimaryColor,
                            fontWeight: FontWeight.w700,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: enabled
                              ? (isDark
                                  ? const Color(0xFF1E3A8A)
                                      .withValues(alpha: 0.4)
                                  : AppColors.primarySoft)
                              : (isDark
                                  ? const Color(0xFF334155)
                                  : AppColors.background),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          enabled
                              ? 'Niv. ${stats.currentDifficulty}'
                              : 'Bientôt',
                          style: AppTextStyles.labelSmall.copyWith(
                            color: enabled
                                ? AppColors.primaryLight
                                : context.textSecondaryColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    type.subtitleFr,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: context.textSecondaryColor,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      for (int i = 1; i <= 3; i++)
                        Padding(
                          padding: const EdgeInsets.only(right: 2),
                          child: Icon(
                            i <= stats.bestStars
                                ? Icons.star_rounded
                                : Icons.star_outline_rounded,
                            size: 16,
                            color: i <= stats.bestStars
                                ? AppColors.tertiary
                                : AppColors.textMuted,
                          ),
                        ),
                      const SizedBox(width: 10),
                      if (stats.bestScore > 0)
                        Text(
                          'Record : ${stats.bestScore}',
                          style: AppTextStyles.labelSmall.copyWith(
                            color: AppColors.secondary,
                          ),
                        )
                      else
                        Text(
                          enabled ? 'Prêt à jouer' : 'Étape suivante',
                          style: AppTextStyles.labelSmall.copyWith(
                            color: context.textSecondaryColor,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            Icon(
              enabled ? Icons.arrow_forward_ios_rounded : Icons.lock_outline_rounded,
              size: 16,
              color: AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}
