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

  static const List<FridgeItem> fridgeCatalog = [
    FridgeItem(name: 'Pomme', calories: 95, quantity: 1),
    FridgeItem(name: 'Avocat', calories: 160, quantity: 1),
    FridgeItem(name: 'Banane', calories: 105, quantity: 2),
    FridgeItem(name: 'Orange', calories: 62, quantity: 1),
    FridgeItem(name: 'Fraise', calories: 32, quantity: 6),
    FridgeItem(name: 'Myrtille', calories: 57, quantity: 1),
    FridgeItem(name: 'Carotte', calories: 41, quantity: 2),
    FridgeItem(name: 'Tomate', calories: 22, quantity: 2),
    FridgeItem(name: 'Épinards', calories: 23, quantity: 1),
    FridgeItem(name: 'Salade', calories: 15, quantity: 1),
    FridgeItem(name: 'Concombre', calories: 16, quantity: 1),
    FridgeItem(name: 'Brocoli', calories: 55, quantity: 1),
    FridgeItem(name: 'Œufs', calories: 78, quantity: 4),
    FridgeItem(name: 'Blanc de poulet', calories: 165, quantity: 1),
    FridgeItem(name: 'Saumon', calories: 208, quantity: 1),
    FridgeItem(name: 'Thon', calories: 132, quantity: 1),
    FridgeItem(name: 'Tofu', calories: 144, quantity: 1),
    FridgeItem(name: 'Yaourt', calories: 100, quantity: 2),
    FridgeItem(name: 'Lait', calories: 122, quantity: 1),
    FridgeItem(name: 'Fromage', calories: 113, quantity: 1),
    FridgeItem(name: 'Riz', calories: 206, quantity: 1),
    FridgeItem(name: 'Pâtes', calories: 220, quantity: 1),
    FridgeItem(name: 'Pain', calories: 80, quantity: 2),
    FridgeItem(name: 'Avoine', calories: 150, quantity: 1),
    FridgeItem(name: 'Pomme de terre', calories: 154, quantity: 1),
    FridgeItem(name: 'Huile d\'olive', calories: 119, quantity: 1),
    FridgeItem(name: 'Citron', calories: 29, quantity: 1),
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
    Meal(
      name: 'Tartine avocat et œuf',
      ingredients: ['Avocat', 'Pain', 'Œufs'],
      calories: 410,
      steps: 'Écrasez l\'avocat sur le pain, ajoutez un œuf mollet.',
    ),
    Meal(
      name: 'Salade pomme et fromage',
      ingredients: ['Pomme', 'Salade', 'Fromage'],
      calories: 290,
      steps: 'Mélangez la salade, la pomme en dés et le fromage.',
    ),
    Meal(
      name: 'Porridge pomme et avoine',
      ingredients: ['Avoine', 'Pomme', 'Lait'],
      calories: 380,
      steps: 'Faites cuire l\'avoine avec le lait, ajoutez la pomme râpée.',
    ),
    Meal(
      name: 'Bol yaourt et myrtilles',
      ingredients: ['Yaourt', 'Myrtille'],
      calories: 210,
      steps: 'Mélangez les myrtilles au yaourt.',
    ),
    Meal(
      name: 'Saumon et brocoli',
      ingredients: ['Saumon', 'Brocoli', 'Citron'],
      calories: 490,
      steps: 'Cuisez le saumon et le brocoli, arrosez de citron.',
    ),
    Meal(
      name: 'Salade thon et tomate',
      ingredients: ['Thon', 'Tomate', 'Concombre'],
      calories: 265,
      steps: 'Mélangez le thon, la tomate et le concombre.',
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
