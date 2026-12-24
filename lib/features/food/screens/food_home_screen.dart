import 'package:flutter/material.dart';
import 'package:stepquest/features/exercises/screens/exercises_hub_screen.dart';
import '../../../core/theme/app_colors.dart';
import '../../../widgets/app_bottom_navigation.dart';
import '../../../state/app_state_provider.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/coin_balance.dart';
import '../../../widgets/metric_card.dart';
import '../../marketplace/screens/marketplace_home_screen.dart';
import '../../user/screens/account_settings_screen.dart';
import '../../user/screens/user_home_screen.dart';
import '../../user/screens/user_profile_screen.dart';
import '../data/food_catalog.dart';
import 'fridge_screen.dart';
import 'suggestions_screen.dart';
import 'meal_log_screen.dart';

class FoodHomeScreen extends StatelessWidget {
  const FoodHomeScreen({super.key});

  void _onBottomNavTapped(BuildContext context, int index) {
    Widget? target;
    if (index == 0) {
      target = const UserHomeScreen();
    } else if (index == 1) {
      target = const ExercisesHubScreen();
    } else if (index == 2) {
      target = const MarketplaceHomeScreen();
    } else if (index == 3) {
      target = const UserProfileScreen();
    } else if (index == 4) {
      target = const AccountSettingsScreen();
    } else if (index == 5) {
      target = const FoodHomeScreen();
    }
    if (target != null) {
      Navigator.of(context)
          .pushReplacement(MaterialPageRoute(builder: (_) => target!));
    }
  }
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? Colors.white : AppColors.textPrimary;
    final textSecondary =
        isDark ? const Color(0xFF94A3B8) : AppColors.textSecondary;
    final food = context.food;
    final progress = (food.netCalories / food.dailyGoal).clamp(0.0, 1.0);

    return Scaffold(
      backgroundColor: isDark ? AppColors.navyDark : AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'EcoFood',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Mangez mieux, gagnez des récompenses',
                        style: TextStyle(fontSize: 13, color: textSecondary),
                      ),
                    ],
                  ),
                  CoinBalance(
                    balance: context.wallet.balance,
                    isCompact: true,
                    onTap: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              AppCard(
                padding: const EdgeInsets.all(18),
                onTap: () => _showGoalDialog(context),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.tune_rounded,
                                size: 16, color: AppColors.primary),
                            const SizedBox(width: 6),
                            Text(
                              'Objectif du jour',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: textPrimary,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          '${food.dailyGoal} kcal',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 10,
                        backgroundColor: isDark
                            ? const Color(0xFF334155)
                            : AppColors.divider,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          AppColors.secondary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: MetricCard(
                            label: 'Entrées',
                            value: '${food.caloriesIn}',
                            subtitle: 'kcal',
                            valueColor: AppColors.tertiary,
                            icon: Icons.restaurant_rounded,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: MetricCard(
                            label: 'Brûlées',
                            value: '${food.caloriesBurned}',
                            subtitle: 'kcal',
                            valueColor: AppColors.secondary,
                            icon: Icons.directions_walk_rounded,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: MetricCard(
                            label: 'Net',
                            value: '${food.netCalories}',
                            subtitle: 'kcal',
                            valueColor: AppColors.primary,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: MetricCard(
                            label: 'Restant',
                            value: '${food.remainingCalories}',
                            subtitle: 'kcal',
                            valueColor: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              AppCard(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.directions_walk_rounded,
                          color: AppColors.primary),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Capteur de pas',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            food.stepSensorAvailable
                                ? '${food.steps} pas · ${food.caloriesBurned} kcal brûlées'
                                : 'Capteur de pas indisponible sur cet appareil',
                            style: TextStyle(fontSize: 12, color: textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: MetricCard(
                      label: 'Mon frigo',
                      value: '${food.fridgeItems.length}',
                      subtitle: 'aliments',
                      valueColor: AppColors.primary,
                      icon: Icons.kitchen_rounded,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const FridgeScreen(),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: MetricCard(
                      label: 'Suggestions',
                      value: '${food.suggestions.length}',
                      subtitle: 'repas',
                      valueColor: AppColors.secondary,
                      icon: Icons.auto_awesome_rounded,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const SuggestionsScreen(),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              MetricCard(
                label: 'Journal des repas',
                value: '${food.loggedMeals.length}',
                subtitle: 'repas enregistrés · ${food.totalXp} XP',
                valueColor: AppColors.tertiary,
                icon: Icons.receipt_long_rounded,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const MealLogScreen(),
                    ),
                  );
                },
              ),
              const SizedBox(height: 20),
              Text(
                'Catalogue : ${FoodCatalog.meals.length} repas disponibles',
                style: TextStyle(fontSize: 12, color: textSecondary),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: AppBottomNavigation(
        currentIndex: 5,
        onTap: (index) => _onBottomNavTapped(context, index),
        items: AppBottomNavigation.userNavItems,
      ),
    );
  }
  void _showGoalDialog(BuildContext context) {
    int selected = context.food.dailyGoal;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Objectif calorique'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('$selected kcal / jour',
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              Slider(
                value: selected.toDouble(),
                min: 1000,
                max: 4000,
                divisions: 60,
                label: '$selected kcal',
                onChanged: (value) =>
                    setState(() => selected = value.round()),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () {
                context.food.setDailyGoal(selected);
                Navigator.of(dialogContext).pop();
              },
              child: const Text('Enregistrer'),
            ),
          ],
        ),
      ),
    );
  }

}
