import '../models/fridge_item.dart';
import '../models/meal.dart';

class FoodReward {
  final int coins;
  final int xp;

  const FoodReward({required this.coins, required this.xp});
}

class FoodCatalog {
  FoodCatalog._();

  static const List<FridgeItem> sampleFridge = [
    FridgeItem(name: 'Œufs', calories: 78, quantity: 4),
    FridgeItem(name: 'Tomate', calories: 22, quantity: 2),
    FridgeItem(name: 'Épinards', calories: 23, quantity: 1),
    FridgeItem(name: 'Blanc de poulet', calories: 165, quantity: 1),
    FridgeItem(name: 'Riz', calories: 206, quantity: 1),
    FridgeItem(name: 'Yaourt', calories: 100, quantity: 2),
    FridgeItem(name: 'Banane', calories: 105, quantity: 2),
  ];

  static const List<Meal> meals = [
    Meal(
      name: 'Omelette aux épinards',
      ingredients: ['Œufs', 'Épinards', 'Tomate'],
      calories: 320,
      steps: 'Battez les œufs, faites cuire avec les épinards et la tomate.',
    ),
    Meal(
      name: 'Bol de poulet et riz',
      ingredients: ['Blanc de poulet', 'Riz', 'Tomate'],
      calories: 540,
      steps: 'Grillez le poulet, servez sur le riz avec la tomate.',
    ),
    Meal(
      name: 'Bol banane et yaourt',
      ingredients: ['Banane', 'Yaourt'],
      calories: 260,
      steps: 'Tranchez la banane sur le yaourt.',
    ),
    Meal(
      name: 'Brouillade tomate et œufs',
      ingredients: ['Œufs', 'Tomate'],
      calories: 210,
      steps: 'Brouillez les œufs avec la tomate coupée en dés.',
    ),
  ];

  static List<Meal> suggestMeals(Iterable<FridgeItem> fridgeItems) {
    final have = fridgeItems.map((item) => item.name.toLowerCase()).toSet();
    return meals
        .where((meal) => meal.ingredients
            .every((ingredient) => have.contains(ingredient.toLowerCase())))
        .toList();
  }

  static FoodReward rewardFor(Meal meal) {
    final xp = (meal.calories / 10).round().clamp(5, 100);
    final coins = (meal.calories / 40).round().clamp(5, 25);
    return FoodReward(coins: coins, xp: xp);
  }
}
