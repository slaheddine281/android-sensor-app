import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/app_theme.dart';
import '../../../widgets/app_card.dart';
import '../gamification/gamification_engine.dart';
import '../models/exercise_type.dart';

/// Carte Daily Mix affichée dans `ExercisesHubScreen`.
class DailyMixCard extends StatelessWidget {
  final DailyMixStatus status;
  final int implementedCount;
  final ValueChanged<ExerciseType> onPickTap;

  const DailyMixCard({
    super.key,
    required this.status,
    required this.implementedCount,
    required this.onPickTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;

    return AppCard(
      padding: const EdgeInsets.all(16),
      borderColor: status.bonusClaimed
          ? AppColors.secondary.withValues(alpha: 0.5)
          : AppColors.primary.withValues(alpha: 0.35),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: (status.bonusClaimed
                          ? AppColors.secondary
                          : AppColors.primary)
                      .withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  status.bonusClaimed
                      ? Icons.verified_rounded
                      : Icons.shuffle_rounded,
                  size: 20,
                  color: status.bonusClaimed
                      ? AppColors.secondary
                      : AppColors.primaryLight,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Daily Mix',
                      style: AppTextStyles.titleSmall.copyWith(
                        color: context.textPrimaryColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      status.isUnlocked
                          ? (status.bonusClaimed
                              ? 'Complété aujourd\'hui ! Bonus récupéré.'
                              : '${status.completedCount}/3 terminés aujourd\'hui')
                          : 'Débloque 3 exercices pour activer le Daily Mix ($implementedCount/3)',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: context.textSecondaryColor,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: (status.bonusClaimed
                          ? AppColors.secondary
                          : AppColors.tertiary)
                      .withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '+${status.bonusXp} XP',
                  style: AppTextStyles.labelSmall.copyWith(
                    color: status.bonusClaimed
                        ? AppColors.secondary
                        : AppColors.tertiary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          if (status.isUnlocked) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                for (int i = 0; i < status.picks.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    child: _buildPickChip(
                      context,
                      status.picks[i],
                      completed: status.completedToday.contains(status.picks[i]),
                      isDark: isDark,
                    ),
                  ),
                ],
              ],
            ),
          ] else ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: (implementedCount / 3.0).clamp(0.0, 1.0),
                minHeight: 6,
                backgroundColor: context.borderColor,
                valueColor:
                    const AlwaysStoppedAnimation<Color>(AppColors.primary),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPickChip(
    BuildContext context,
    ExerciseType type, {
    required bool completed,
    required bool isDark,
  }) {
    return InkWell(
      onTap: () => onPickTap(type),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        decoration: BoxDecoration(
          color: completed
              ? AppColors.secondary.withValues(alpha: isDark ? 0.2 : 0.12)
              : (isDark ? const Color(0xFF0F172A) : AppColors.background),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: completed
                ? AppColors.secondary.withValues(alpha: 0.5)
                : context.borderColor,
          ),
        ),
        child: Column(
          children: [
            Icon(
              completed ? Icons.check_circle_rounded : type.icon,
              size: 20,
              color: completed ? AppColors.secondary : type.accentColor,
            ),
            const SizedBox(height: 4),
            Text(
              type.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: AppTextStyles.labelSmall.copyWith(
                fontSize: 10,
                color: context.textPrimaryColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
