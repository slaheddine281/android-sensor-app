import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';

/// Barre de comparaison temps réel Joueur vs Fantôme (meilleure session).
class GhostRaceBar extends StatelessWidget {
  final int playerScore;
  final int ghostScore;
  final int targetScore;
  final bool hasGhost;

  const GhostRaceBar({
    super.key,
    required this.playerScore,
    required this.ghostScore,
    required this.targetScore,
    required this.hasGhost,
  });

  @override
  Widget build(BuildContext context) {
    final safeTarget = targetScore > 0 ? targetScore : 1;
    final playerRatio = (playerScore / safeTarget).clamp(0.0, 1.0);
    final ghostRatio = (ghostScore / safeTarget).clamp(0.0, 1.0);
    final delta = playerScore - ghostScore;
    final ahead = delta >= 0;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.navyCard.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF334155)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                hasGhost ? 'Course vs Fantôme' : 'Progression',
                style: AppTextStyles.labelSmall.copyWith(
                  color: AppColors.textWhite70,
                ),
              ),
              Text(
                hasGhost
                    ? (ahead ? '+$delta pts d\'avance' : '$delta pts')
                    : '$playerScore / $targetScore',
                style: AppTextStyles.labelSmall.copyWith(
                  color: hasGhost
                      ? (ahead ? AppColors.secondary : AppColors.tertiary)
                      : AppColors.primaryLight,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              return SizedBox(
                height: 16,
                child: Stack(
                  alignment: Alignment.centerLeft,
                  children: [
                    Container(
                      height: 8,
                      width: width,
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F172A),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 120),
                      height: 8,
                      width: width * playerRatio,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppColors.primary, AppColors.secondary],
                        ),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    if (hasGhost)
                      Positioned(
                        left: (width * ghostRatio - 6).clamp(0.0, width - 12),
                        child: Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.9),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.tertiary,
                              width: 2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.tertiary.withValues(alpha: 0.5),
                                blurRadius: 6,
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
