import 'package:cloud_firestore/cloud_firestore.dart';

class FoodItem {
  final String id;
  final String name;
  final String brand;       // e.g. "Chobani", "Fairlife", "USDA Organic"
  final double calories;
  final double protein;
  final double carbs;
  final double fat;
  final double fiber;
  final double sugar;       // in grams (e.g. 5.0)
  final double sodium;      // in milligrams (e.g. 150.0)
  final double potassium;   // in milligrams (e.g. 350.0)
  final String imageUrl;    // image URL from public domain / Unsplash
  final double servingSize; // standard size quantity (e.g. 100.0)
  final String servingUnit; // unit of serving size (e.g. "g", "piece", "ml")
  final String category;    // e.g. "Protein", "Fruit", "Vegetable", "Grain", "Dairy", "Snack", "Beverage", "Other"
  final String cuisine;     // e.g. "South Indian", "North Indian", "Western", "Other"
  final String dietType;    // e.g. "Vegetarian", "Non-Vegetarian", "Vegan"
  final List<String> mealTypes; // e.g. ["Breakfast", "Snack"]
  final List<String> healthTags; // e.g. ["Weight Loss", "Muscle Gain", "Diabetes Friendly", "Heart Healthy", "High Protein", "High Fiber"]
  final List<String> allergens;  // e.g. ["Milk", "Gluten", "Nuts", "Soy", "Eggs"]
  final String mealTimeRecommendation; // e.g. "Morning", "Afternoon", "Night"
  final double saturatedFat;     // in grams (e.g. 2.5)
  final String ingredients;      // ingredients list text
  final String nutritionGrade;   // e.g. "a", "b", "c", "d", "e"
  final int? novaGroup;          // e.g. 1, 2, 3, 4
  final String ecoScore;         // e.g. "a", "b", "c", "d", "e", "unknown"

  FoodItem({
    required this.id,
    required this.name,
    this.brand = '',
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.fiber,
    this.sugar = 0.0,
    this.sodium = 0.0,
    this.potassium = 0.0,
    this.imageUrl = '',
    required this.servingSize,
    required this.servingUnit,
    required this.category,
    this.cuisine = '',
    this.dietType = 'Vegetarian',
    this.mealTypes = const [],
    this.healthTags = const [],
    this.allergens = const [],
    this.mealTimeRecommendation = '',
    this.saturatedFat = 0.0,
    this.ingredients = '',
    this.nutritionGrade = '',
    this.novaGroup,
    this.ecoScore = '',
  });

  factory FoodItem.fromMap(Map<String, dynamic> data, [String id = '']) {
    return FoodItem(
      id: id.isNotEmpty ? id : (data['id'] ?? ''),
      name: data['name'] ?? '',
      brand: data['brand'] ?? '',
      calories: (data['calories'] as num?)?.toDouble() ?? 0.0,
      protein: (data['protein'] as num?)?.toDouble() ?? 0.0,
      carbs: (data['carbs'] as num?)?.toDouble() ?? 0.0,
      fat: (data['fat'] as num?)?.toDouble() ?? 0.0,
      fiber: (data['fiber'] as num?)?.toDouble() ?? 0.0,
      sugar: (data['sugar'] as num?)?.toDouble() ?? 0.0,
      sodium: (data['sodium'] as num?)?.toDouble() ?? 0.0,
      potassium: (data['potassium'] as num?)?.toDouble() ?? 0.0,
      imageUrl: data['imageUrl'] ?? '',
      servingSize: (data['servingSize'] as num?)?.toDouble() ?? 100.0,
      servingUnit: data['servingUnit'] ?? 'g',
      category: data['category'] ?? 'Other',
      cuisine: data['cuisine'] ?? '',
      dietType: data['dietType'] ?? 'Vegetarian',
      mealTypes: List<String>.from(data['mealTypes'] ?? []),
      healthTags: List<String>.from(data['healthTags'] ?? []),
      allergens: List<String>.from(data['allergens'] ?? []),
      mealTimeRecommendation: data['mealTimeRecommendation'] ?? '',
      saturatedFat: (data['saturatedFat'] as num?)?.toDouble() ?? 0.0,
      ingredients: data['ingredients'] ?? '',
      nutritionGrade: data['nutritionGrade'] ?? '',
      novaGroup: (data['novaGroup'] as num?)?.toInt(),
      ecoScore: data['ecoScore'] ?? '',
    );
  }

  factory FoodItem.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    return FoodItem.fromMap(doc.data() ?? {}, doc.id);
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'brand': brand,
      'calories': calories,
      'protein': protein,
      'carbs': carbs,
      'fat': fat,
      'fiber': fiber,
      'sugar': sugar,
      'sodium': sodium,
      'potassium': potassium,
      'imageUrl': imageUrl,
      'servingSize': servingSize,
      'servingUnit': servingUnit,
      'category': category,
      'cuisine': cuisine,
      'dietType': dietType,
      'mealTypes': mealTypes,
      'healthTags': healthTags,
      'allergens': allergens,
      'mealTimeRecommendation': mealTimeRecommendation,
      'saturatedFat': saturatedFat,
      'ingredients': ingredients,
      'nutritionGrade': nutritionGrade,
      'novaGroup': novaGroup,
      'ecoScore': ecoScore,
    };
  }

  Map<String, dynamic> toMap() => toFirestore();

  FoodItem copyWith({
    String? id,
    String? name,
    String? brand,
    double? calories,
    double? protein,
    double? carbs,
    double? fat,
    double? fiber,
    double? sugar,
    double? sodium,
    double? potassium,
    String? imageUrl,
    double? servingSize,
    String? servingUnit,
    String? category,
    String? cuisine,
    String? dietType,
    List<String>? mealTypes,
    List<String>? healthTags,
    List<String>? allergens,
    String? mealTimeRecommendation,
    double? saturatedFat,
    String? ingredients,
    String? nutritionGrade,
    int? novaGroup,
    String? ecoScore,
  }) {
    return FoodItem(
      id: id ?? this.id,
      name: name ?? this.name,
      brand: brand ?? this.brand,
      calories: calories ?? this.calories,
      protein: protein ?? this.protein,
      carbs: carbs ?? this.carbs,
      fat: fat ?? this.fat,
      fiber: fiber ?? this.fiber,
      sugar: sugar ?? this.sugar,
      sodium: sodium ?? this.sodium,
      potassium: potassium ?? this.potassium,
      imageUrl: imageUrl ?? this.imageUrl,
      servingSize: servingSize ?? this.servingSize,
      servingUnit: servingUnit ?? this.servingUnit,
      category: category ?? this.category,
      cuisine: cuisine ?? this.cuisine,
      dietType: dietType ?? this.dietType,
      mealTypes: mealTypes ?? this.mealTypes,
      healthTags: healthTags ?? this.healthTags,
      allergens: allergens ?? this.allergens,
      mealTimeRecommendation: mealTimeRecommendation ?? this.mealTimeRecommendation,
      saturatedFat: saturatedFat ?? this.saturatedFat,
      ingredients: ingredients ?? this.ingredients,
      nutritionGrade: nutritionGrade ?? this.nutritionGrade,
      novaGroup: novaGroup ?? this.novaGroup,
      ecoScore: ecoScore ?? this.ecoScore,
    );
  }
}
