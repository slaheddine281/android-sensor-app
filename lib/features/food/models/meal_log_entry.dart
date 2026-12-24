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

  Map<String, dynamic> toMap() => {
        'meal': meal.toMap(),
        'loggedAt': loggedAt.toIso8601String(),
        'coinsEarned': coinsEarned,
        'xpEarned': xpEarned,
      };

  factory MealLogEntry.fromMap(Map<String, dynamic> map) => MealLogEntry(
        meal: Meal.fromMap(Map<String, dynamic>.from(map['meal'] as Map)),
        loggedAt: DateTime.tryParse(map['loggedAt'] as String? ?? '') ??
            DateTime.now(),
        coinsEarned: (map['coinsEarned'] as num?)?.toInt() ?? 0,
        xpEarned: (map['xpEarned'] as num?)?.toInt() ?? 0,
      );
}
