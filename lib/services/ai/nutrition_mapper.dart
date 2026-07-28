import '../../models/food_item.dart';
import '../../utils/food_catalog.dart';

/// Reusable mapper for parsing raw AI vision json/map responses and converting them
/// into enriched domain FoodItem models with scaled macros and fallback defaults.
class NutritionMapper {
  NutritionMapper._();

  /// Converts raw AI Vision Map data into a strongly typed FoodItem instance.
  static FoodItem mapRawDataToFoodItem(
    Map<String, dynamic> rawData, {
    String defaultCategory = 'Prepared Dish',
  }) {
    final name = rawData['food_name']?.toString() ?? rawData['name']?.toString() ?? 'Detected Dish';
    final brand = rawData['brand']?.toString() ?? 'AI Vision Detected';
    
    final calories = (rawData['calories'] as num?)?.toDouble() ?? 250.0;
    final protein = (rawData['protein'] as num?)?.toDouble() ?? 15.0;
    final carbs = (rawData['carbs'] as num?)?.toDouble() ?? 25.0;
    final fat = (rawData['fat'] as num?)?.toDouble() ?? 8.0;
    final fiber = (rawData['fiber'] as num?)?.toDouble() ?? 3.0;
    final servingSize = (rawData['serving_size'] as num?)?.toDouble() ?? 100.0;
    final servingUnit = rawData['serving_unit']?.toString() ?? 'g';

    final category = rawData['category']?.toString() ?? defaultCategory;
    final ingredients = rawData['ingredients']?.toString() ?? 'Fresh ingredients';

    final food = FoodItem(
      id: 'ai_vision_${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      brand: brand,
      calories: calories,
      protein: protein,
      carbs: carbs,
      fat: fat,
      fiber: fiber,
      servingSize: servingSize,
      servingUnit: servingUnit,
      category: category,
      ingredients: ingredients,
    );

    return FoodCatalog.enrichFoodItem(food);
  }

  /// Calculates scaled nutritional values based on serving multiplier.
  static Map<String, double> calculateScaledNutrition(FoodItem item, double targetQuantity) {
    final multiplier = targetQuantity / item.servingSize;
    return {
      'calories': item.calories * multiplier,
      'protein': item.protein * multiplier,
      'carbs': item.carbs * multiplier,
      'fat': item.fat * multiplier,
      'fiber': item.fiber * multiplier,
    };
  }
}
