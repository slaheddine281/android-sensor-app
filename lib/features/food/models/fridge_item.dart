class FridgeItem {
  final String name;
  final int calories;
  final int quantity;
  final int sizePercent;
  final String? imageUrl;

  const FridgeItem({
    required this.name,
    required this.calories,
    this.quantity = 1,
    this.sizePercent = 100,
    this.imageUrl,
  });

  int get totalCalories => (calories * quantity * sizePercent / 100).round();

  FridgeItem copyWith({int? quantity, int? sizePercent}) => FridgeItem(
        name: name,
        calories: calories,
        quantity: quantity ?? this.quantity,
        sizePercent: sizePercent ?? this.sizePercent,
        imageUrl: imageUrl,
      );

  Map<String, dynamic> toMap() => {
        'name': name,
        'calories': calories,
        'quantity': quantity,
        'sizePercent': sizePercent,
        if (imageUrl != null) 'imageUrl': imageUrl,
      };

  factory FridgeItem.fromMap(Map<String, dynamic> map) => FridgeItem(
        name: map['name'] as String,
        calories: (map['calories'] as num).toInt(),
        quantity: (map['quantity'] as num?)?.toInt() ?? 1,
        sizePercent: (map['sizePercent'] as num?)?.toInt() ?? 100,
        imageUrl: map['imageUrl'] as String?,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FridgeItem &&
          other.name.toLowerCase() == name.toLowerCase();

  @override
  int get hashCode => name.toLowerCase().hashCode;
}
