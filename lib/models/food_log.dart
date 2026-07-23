import 'package:cloud_firestore/cloud_firestore.dart';

class FoodLog {
  final String id;
  final String name;
  final String foodId;
  final double servingSize;
  final double quantity;
  final double calories;
  final double protein;
  final double carbs;
  final double fat;
  final double fiber;
  final String mealType; // e.g. Breakfast, Lunch, Dinner, Snack
  final DateTime timestamp;
  final String imageUrl;

  FoodLog({
    required this.id,
    required this.name,
    required this.foodId,
    required this.servingSize,
    required this.quantity,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.fiber,
    required this.mealType,
    required this.timestamp,
    required this.imageUrl,
  });

  factory FoodLog.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return FoodLog(
      id: doc.id,
      name: data['name'] ?? '',
      foodId: data['foodId'] ?? '',
      servingSize: (data['servingSize'] as num?)?.toDouble() ?? 100.0,
      quantity: (data['quantity'] as num?)?.toDouble() ?? 1.0,
      calories: (data['calories'] as num?)?.toDouble() ?? 0.0,
      protein: (data['protein'] as num?)?.toDouble() ?? 0.0,
      carbs: (data['carbs'] as num?)?.toDouble() ?? 0.0,
      fat: (data['fat'] as num?)?.toDouble() ?? 0.0,
      fiber: (data['fiber'] as num?)?.toDouble() ?? 0.0,
      mealType: data['mealType'] ?? 'Snack',
      timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      imageUrl: data['imageUrl'] ?? '',
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'foodId': foodId,
      'servingSize': servingSize,
      'quantity': quantity,
      'calories': calories,
      'protein': protein,
      'carbs': carbs,
      'fat': fat,
      'fiber': fiber,
      'mealType': mealType,
      'timestamp': Timestamp.fromDate(timestamp),
      'imageUrl': imageUrl,
    };
  }

  FoodLog copyWith({
    String? id,
    String? name,
    String? foodId,
    double? servingSize,
    double? quantity,
    double? calories,
    double? protein,
    double? carbs,
    double? fat,
    double? fiber,
    String? mealType,
    DateTime? timestamp,
    String? imageUrl,
  }) {
    return FoodLog(
      id: id ?? this.id,
      name: name ?? this.name,
      foodId: foodId ?? this.foodId,
      servingSize: servingSize ?? this.servingSize,
      quantity: quantity ?? this.quantity,
      calories: calories ?? this.calories,
      protein: protein ?? this.protein,
      carbs: carbs ?? this.carbs,
      fat: fat ?? this.fat,
      fiber: fiber ?? this.fiber,
      mealType: mealType ?? this.mealType,
      timestamp: timestamp ?? this.timestamp,
      imageUrl: imageUrl ?? this.imageUrl,
    );
  }
}
