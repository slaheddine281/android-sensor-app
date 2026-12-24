import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../state/app_state_provider.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/app_app_bar.dart';
import '../data/food_catalog.dart';
import '../models/meal.dart';
import 'meal_detail_screen.dart';

class SuggestionsScreen extends StatelessWidget {
  const SuggestionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? Colors.white : AppColors.textPrimary;
    final textSecondary =
        isDark ? const Color(0xFF94A3B8) : AppColors.textSecondary;
    final food = context.food;
    final suggestions = food.suggestions;
    final others = FoodCatalog.meals
        .where((m) => !suggestions.any((s) => s.name == m.name))
        .toList();

    return Scaffold(
      backgroundColor: isDark ? AppColors.navyDark : AppColors.background,
      appBar: const AppAppBar(title: 'Suggestions de repas'),
      body: ListenableBuilder(
        listenable: food,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            Text(
              'Avec votre frigo (${suggestions.length})',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: textPrimary),
            ),
            const SizedBox(height: 4),
            Text(
              'Pr?parables avec les aliments que vous avez',
              style: TextStyle(fontSize: 12, color: textSecondary),
            ),
            const SizedBox(height: 12),
            if (suggestions.isEmpty)
              AppCard(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Aucun repas complet avec votre frigo pour le moment. '
                  'Ajoutez des aliments ou explorez le catalogue ci-dessous.',
                  style: TextStyle(fontSize: 13, color: textSecondary),
                ),
              )
            else
              ...suggestions.map((meal) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _buildMealCard(context, meal, true, isDark, textPrimary, textSecondary,
                        food.fridgeItems.map((i) => i.name.toLowerCase()).toSet()),
                  )),
            const SizedBox(height: 16),
            Text(
              'Tout le catalogue (${FoodCatalog.meals.length})',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: textPrimary),
            ),
            const SizedBox(height: 12),
            ...others.map((meal) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _buildMealCard(context, meal, false, isDark, textPrimary, textSecondary,
                      food.fridgeItems.map((i) => i.name.toLowerCase()).toSet()),
                )),
          ],
        ),
      ),
    );
  }

  Widget _buildMealCard(
    BuildContext context,
    Meal meal,
    bool ready,
    bool isDark,
    Color textPrimary,
    Color textSecondary,
    Set<String> have,
  ) {
    final reward = FoodCatalog.rewardFor(meal);
    final missing = meal.ingredients
        .where((i) => !have.contains(i.toLowerCase()))
        .toList();
    return AppCard(
      padding: const EdgeInsets.all(14),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => MealDetailScreen(meal: meal)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: (ready ? AppColors.secondarySoft : AppColors.primarySoft),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              ready ? Icons.check_circle_rounded : Icons.restaurant_menu_rounded,
              color: ready ? AppColors.secondary : AppColors.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(meal.name,
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: textPrimary)),
                const SizedBox(height: 4),
                Text(
                  '${meal.calories} kcal ? +${reward.coins} Coins ? +${reward.xp} XP',
                  style: TextStyle(fontSize: 12, color: textSecondary),
                ),
                if (!ready && missing.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'Manque : ${missing.join(', ')}',
                      style: const TextStyle(
                          fontSize: 11, color: AppColors.tertiary),
                    ),
                  ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded),
        ],
      ),
    );
  }
}
