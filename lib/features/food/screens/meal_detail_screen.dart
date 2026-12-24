import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../state/app_state_provider.dart';
import '../../../widgets/app_app_bar.dart';
import '../../../widgets/app_card.dart';
import '../data/food_catalog.dart';
import '../models/meal.dart';
import 'meal_log_screen.dart';

class MealDetailScreen extends StatelessWidget {
  final Meal meal;

  const MealDetailScreen({super.key, required this.meal});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? Colors.white : AppColors.textPrimary;
    final textSecondary =
        isDark ? const Color(0xFF94A3B8) : AppColors.textSecondary;
    final reward = FoodCatalog.rewardFor(meal);
    final have = context.food.fridgeItems
        .map((i) => i.name.toLowerCase())
        .toSet();

    return Scaffold(
      backgroundColor: isDark ? AppColors.navyDark : AppColors.background,
      appBar: const AppAppBar(title: 'D?tails du repas'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
        children: [
          Text(meal.name,
              style: TextStyle(
                  fontSize: 22, fontWeight: FontWeight.w800, color: textPrimary)),
          const SizedBox(height: 14),
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: _metric('${meal.calories} kcal', '?nergie',
                      AppColors.tertiary, Icons.local_fire_department_rounded),
                ),
                Expanded(
                  child: _metric('+${reward.coins}', 'Coins',
                      AppColors.secondary, Icons.monetization_on_rounded),
                ),
                Expanded(
                  child: _metric('+${reward.xp}', 'XP',
                      AppColors.primary, Icons.bolt_rounded),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text('Ingr?dients',
              style: TextStyle(
                  fontSize: 16, fontWeight: FontWeight.w700, color: textPrimary)),
          const SizedBox(height: 8),
          ...meal.ingredients.map((ingredient) {
            final present = have.contains(ingredient.toLowerCase());
            return Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Icon(
                    present
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    size: 18,
                    color: present ? AppColors.secondary : AppColors.textMuted,
                  ),
                  const SizedBox(width: 8),
                  Text(ingredient,
                      style: TextStyle(fontSize: 14, color: textPrimary)),
                  const Spacer(),
                  Text(present ? 'Dans le frigo' : '? acheter',
                      style: TextStyle(
                          fontSize: 11,
                          color: present
                              ? AppColors.secondary
                              : textSecondary)),
                ],
              ),
            );
          }),
          const SizedBox(height: 18),
          Text('Pr?paration',
              style: TextStyle(
                  fontSize: 16, fontWeight: FontWeight.w700, color: textPrimary)),
          const SizedBox(height: 8),
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Text(meal.steps,
                style: TextStyle(
                    fontSize: 14, height: 1.5, color: textPrimary)),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {
                final earned = context.food.logMeal(meal);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Repas enregistr? ! +${earned.coins} Coins, +${earned.xp} XP',
                    ),
                    backgroundColor: AppColors.secondary,
                  ),
                );
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute(
                    builder: (_) => const MealLogScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.restaurant_rounded),
              label: const Text('Enregistrer ce repas'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _metric(String value, String label, Color color, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(height: 6),
        Text(value,
            style: TextStyle(
                fontSize: 16, fontWeight: FontWeight.w800, color: color)),
        Text(label,
            style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
      ],
    );
  }
}
