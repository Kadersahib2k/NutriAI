import 'package:cloud_firestore/cloud_firestore.dart';
import 'food_item.dart';

class FavoriteItem {
  final String id;
  final FoodItem foodItem;
  final bool isPinned;
  final String categoryTag; // e.g. "Breakfast", "Lunch", "Snacks", "High Protein", "Favorites"
  final DateTime addedAt;

  FavoriteItem({
    required this.id,
    required this.foodItem,
    this.isPinned = false,
    this.categoryTag = 'Favorites',
    DateTime? addedAt,
  }) : addedAt = addedAt ?? DateTime.now();

  factory FavoriteItem.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    FoodItem food;
    if (data.containsKey('foodItem') && data['foodItem'] is Map<String, dynamic>) {
      food = FoodItem.fromMap(data['foodItem'] as Map<String, dynamic>, doc.id);
    } else {
      food = FoodItem.fromMap(data, doc.id);
    }

    return FavoriteItem(
      id: doc.id,
      foodItem: food,
      isPinned: data['isPinned'] as bool? ?? false,
      categoryTag: data['categoryTag'] as String? ?? food.category,
      addedAt: (data['addedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'id': id,
      'isPinned': isPinned,
      'categoryTag': categoryTag,
      'addedAt': Timestamp.fromDate(addedAt),
      'foodItem': foodItem.toMap(),
      // Flat fields for backward compatibility
      'name': foodItem.name,
      'brand': foodItem.brand,
      'calories': foodItem.calories,
      'protein': foodItem.protein,
      'carbs': foodItem.carbs,
      'fat': foodItem.fat,
      'fiber': foodItem.fiber,
      'servingSize': foodItem.servingSize,
      'servingUnit': foodItem.servingUnit,
      'category': foodItem.category,
    };
  }

  FavoriteItem copyWith({
    bool? isPinned,
    String? categoryTag,
  }) {
    return FavoriteItem(
      id: id,
      foodItem: foodItem,
      isPinned: isPinned ?? this.isPinned,
      categoryTag: categoryTag ?? this.categoryTag,
      addedAt: addedAt,
    );
  }
}
