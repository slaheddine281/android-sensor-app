class Meal {
  final String name;
  final List<String> ingredients;
  final int calories;
  final String steps;

  const Meal({
    required this.name,
    required this.ingredients,
    required this.calories,
    required this.steps,
  });

  Map<String, dynamic> toMap() => {
        'name': name,
        'ingredients': ingredients,
        'calories': calories,
        'steps': steps,
      };

  factory Meal.fromMap(Map<String, dynamic> map) => Meal(
        name: map['name'] as String,
        ingredients:
            (map['ingredients'] as List? ?? const []).map((e) => e.toString()).toList(),
        calories: (map['calories'] as num).toInt(),
        steps: map['steps'] as String? ?? '',
      );
}
