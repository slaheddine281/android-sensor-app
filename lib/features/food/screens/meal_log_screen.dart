import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../state/app_state_provider.dart';
import '../../../widgets/app_app_bar.dart';
import '../../../widgets/app_card.dart';

class MealLogScreen extends StatelessWidget {
  const MealLogScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? Colors.white : AppColors.textPrimary;
    final textSecondary =
        isDark ? const Color(0xFF94A3B8) : AppColors.textSecondary;

    return Scaffold(
      backgroundColor: isDark ? AppColors.navyDark : AppColors.background,
      appBar: const AppAppBar(title: 'Journal des repas'),
      body: ListenableBuilder(
        listenable: context.food,
        builder: (context, _) {
          final entries = context.food.loggedMeals.reversed.toList();
          final totalCoins =
              entries.fold<int>(0, (sum, e) => sum + e.coinsEarned);
          final totalXp = entries.fold<int>(0, (sum, e) => sum + e.xpEarned);

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            children: [
              AppCard(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: _metric('${entries.length}', 'Repas',
                          AppColors.primary),
                    ),
                    Expanded(
                      child: _metric('+$totalCoins', 'Coins',
                          AppColors.secondary),
                    ),
                    Expanded(
                      child: _metric('+$totalXp', 'XP',
                          AppColors.tertiary),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              if (entries.isEmpty)
                AppCard(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      const Icon(Icons.receipt_long_rounded,
                          size: 40, color: AppColors.textMuted),
                      const SizedBox(height: 10),
                      Text(
                        'Aucun repas enregistr? pour le moment.',
                        style: TextStyle(fontSize: 14, color: textSecondary),
                      ),
                    ],
                  ),
                )
              else
                ...entries.map((entry) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: AppCard(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(9),
                              decoration: BoxDecoration(
                                color: AppColors.secondarySoft,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.restaurant_rounded,
                                color: AppColors.secondary,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(entry.meal.name,
                                      style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: textPrimary)),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${entry.meal.calories} kcal ? '
                                    '+${entry.coinsEarned} Coins ? '
                                    '+${entry.xpEarned} XP',
                                    style: TextStyle(
                                        fontSize: 12,
                                        color: textSecondary),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              '${entry.loggedAt.hour.toString().padLeft(2, '0')}:'
                              '${entry.loggedAt.minute.toString().padLeft(2, '0')}',
                              style: TextStyle(
                                  fontSize: 11, color: textSecondary),
                            ),
                          ],
                        ),
                      ),
                    )),
            ],
          );
        },
      ),
    );
  }

  Widget _metric(String value, String label, Color color) {
    return Column(
      children: [
        Text(value,
            style: TextStyle(
                fontSize: 18, fontWeight: FontWeight.w800, color: color)),
        const SizedBox(height: 2),
        Text(label,
            style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
      ],
    );
  }
}
