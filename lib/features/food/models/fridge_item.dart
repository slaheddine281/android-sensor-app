class FridgeItem {
  final String name;
  final int calories;
  final int quantity;
  final String? imageUrl;

  const FridgeItem({
    required this.name,
    required this.calories,
    this.quantity = 1,
    this.imageUrl,
  });

  Map<String, dynamic> toMap() => {
        'name': name,
        'calories': calories,
        'quantity': quantity,
        if (imageUrl != null) 'imageUrl': imageUrl,
      };

  factory FridgeItem.fromMap(Map<String, dynamic> map) => FridgeItem(
        name: map['name'] as String,
        calories: (map['calories'] as num).toInt(),
        quantity: (map['quantity'] as num?)?.toInt() ?? 1,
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
