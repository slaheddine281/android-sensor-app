import 'meal.dart';

class MealLogEntry {
  final Meal meal;
  final DateTime loggedAt;
  final int coinsEarned;
  final int xpEarned;

  const MealLogEntry({
    required this.meal,
    required this.loggedAt,
    required this.coinsEarned,
    required this.xpEarned,
  });
}
