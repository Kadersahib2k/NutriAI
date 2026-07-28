import 'package:cloud_firestore/cloud_firestore.dart';
import 'food_item.dart';

class MealTemplateItem {
  final String foodId;
  final String name;
  final double servingSize;
  final String servingUnit;
  final double quantity;
  final double calories;
  final double protein;
  final double carbs;
  final double fat;
  final double fiber;

  MealTemplateItem({
    required this.foodId,
    required this.name,
    required this.servingSize,
    required this.servingUnit,
    required this.quantity,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.fiber,
  });

  factory MealTemplateItem.fromFoodItem(FoodItem item, {double quantity = 100.0}) {
    final multiplier = quantity / (item.servingSize > 0 ? item.servingSize : 100.0);
    return MealTemplateItem(
      foodId: item.id,
      name: item.name,
      servingSize: item.servingSize,
      servingUnit: item.servingUnit,
      quantity: quantity,
      calories: item.calories * multiplier,
      protein: item.protein * multiplier,
      carbs: item.carbs * multiplier,
      fat: item.fat * multiplier,
      fiber: item.fiber * multiplier,
    );
  }

  factory MealTemplateItem.fromMap(Map<String, dynamic> data) {
    return MealTemplateItem(
      foodId: data['foodId'] ?? '',
      name: data['name'] ?? '',
      servingSize: (data['servingSize'] as num?)?.toDouble() ?? 100.0,
      servingUnit: data['servingUnit'] ?? 'g',
      quantity: (data['quantity'] as num?)?.toDouble() ?? 100.0,
      calories: (data['calories'] as num?)?.toDouble() ?? 0.0,
      protein: (data['protein'] as num?)?.toDouble() ?? 0.0,
      carbs: (data['carbs'] as num?)?.toDouble() ?? 0.0,
      fat: (data['fat'] as num?)?.toDouble() ?? 0.0,
      fiber: (data['fiber'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'foodId': foodId,
      'name': name,
      'servingSize': servingSize,
      'servingUnit': servingUnit,
      'quantity': quantity,
      'calories': calories,
      'protein': protein,
      'carbs': carbs,
      'fat': fat,
      'fiber': fiber,
    };
  }
}

class MealTemplate {
  final String id;
  final String name; // e.g. "Morning Breakfast", "Office Lunch", "Post Workout Meal", "Healthy Dinner"
  final String category; // "Breakfast", "Lunch", "Dinner", "Snack"
  final List<MealTemplateItem> items;
  final DateTime createdAt;

  MealTemplate({
    required this.id,
    required this.name,
    required this.category,
    required this.items,
    required this.createdAt,
  });

  double get totalCalories => items.fold(0.0, (acc, i) => acc + i.calories);
  double get totalProtein => items.fold(0.0, (acc, i) => acc + i.protein);
  double get totalCarbs => items.fold(0.0, (acc, i) => acc + i.carbs);
  double get totalFat => items.fold(0.0, (acc, i) => acc + i.fat);

  factory MealTemplate.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    final itemsJson = (data['items'] as List<dynamic>?) ?? [];
    final itemsList = itemsJson.map((i) => MealTemplateItem.fromMap(i as Map<String, dynamic>)).toList();

    return MealTemplate(
      id: doc.id,
      name: data['name'] ?? '',
      category: data['category'] ?? 'Breakfast',
      items: itemsList,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'category': category,
      'items': items.map((i) => i.toMap()).toList(),
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  MealTemplate copyWith({
    String? id,
    String? name,
    String? category,
    List<MealTemplateItem>? items,
    DateTime? createdAt,
  }) {
    return MealTemplate(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      items: items ?? this.items,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
