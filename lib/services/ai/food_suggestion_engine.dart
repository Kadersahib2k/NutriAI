import '../../models/food_item.dart';
import '../../models/food_log.dart';
import '../../utils/food_catalog.dart';

/// Intelligent suggestion engine providing alternative dish predictions,
/// goal-based food recommendations, frequently eaten foods, and recently logged meals.
class FoodSuggestionEngine {
  FoodSuggestionEngine._();

  /// Generates alternative food suggestions if AI detection is ambiguous or has lower confidence.
  static List<FoodItem> generateAlternatives(FoodItem detectedItem) {
    final catalog = FoodCatalog.defaultFoods;
    
    final categoryMatches = catalog.where(
      (item) => item.id != detectedItem.id && item.category == detectedItem.category,
    ).toList();

    if (categoryMatches.isNotEmpty) {
      return categoryMatches.take(3).toList();
    }

    return catalog.where((item) => item.id != detectedItem.id).take(3).toList();
  }

  /// 1. FREQUENTLY EATEN FOODS
  /// Analyzes recent food logs to find the user's most frequently logged items.
  static List<FoodItem> getFrequentlyEatenFoods(List<FoodLog> recentLogs) {
    final catalog = FoodCatalog.defaultFoods;
    if (recentLogs.isEmpty) {
      return catalog.take(4).toList();
    }

    final counts = <String, int>{};
    for (final log in recentLogs) {
      counts[log.name] = (counts[log.name] ?? 0) + 1;
    }

    final sortedNames = counts.keys.toList()
      ..sort((a, b) => (counts[b] ?? 0).compareTo(counts[a] ?? 0));

    final List<FoodItem> frequentItems = [];
    for (final name in sortedNames) {
      final matched = catalog.firstWhere(
        (f) => f.name.toLowerCase() == name.toLowerCase(),
        orElse: () => catalog.first,
      );
      if (!frequentItems.contains(matched)) {
        frequentItems.add(matched);
      }
    }

    if (frequentItems.length < 4) {
      for (final defaultItem in catalog) {
        if (!frequentItems.contains(defaultItem)) {
          frequentItems.add(defaultItem);
        }
        if (frequentItems.length >= 4) break;
      }
    }

    return frequentItems.take(4).toList();
  }

  /// 2. RECENTLY LOGGED MEALS
  /// Retrieves the most recent unique meal logs.
  static List<FoodItem> getRecentlyLoggedMeals(List<FoodLog> recentLogs) {
    final catalog = FoodCatalog.defaultFoods;
    if (recentLogs.isEmpty) {
      return catalog.skip(1).take(4).toList();
    }

    final List<FoodItem> recentItems = [];
    for (final log in recentLogs.reversed) {
      final matched = catalog.firstWhere(
        (f) => f.name.toLowerCase() == log.name.toLowerCase(),
        orElse: () => FoodItem(
          id: log.id,
          name: log.name,
          calories: log.calories,
          protein: log.protein,
          carbs: log.carbs,
          fat: log.fat,
          fiber: log.fiber,
          servingSize: log.servingSize,
          servingUnit: 'g',
          category: 'Logged Meal',
        ),
      );
      if (!recentItems.any((item) => item.name == matched.name)) {
        recentItems.add(matched);
      }
      if (recentItems.length >= 4) break;
    }

    return recentItems;
  }

  /// 3. GOAL-BASED RECOMMENDED FOODS (Rule-based Logic)
  /// Weight Loss -> High-protein, lower-calorie options (protein >= 15g, calories <= 220)
  /// Muscle Gain -> Higher protein and calorie options (protein >= 20g or calories >= 250)
  /// Maintenance -> Balanced macros and fiber-rich options
  static List<FoodItem> getGoalBasedRecommendations(String userGoal) {
    final catalog = FoodCatalog.defaultFoods;
    final cleanGoal = userGoal.toLowerCase();

    if (cleanGoal.contains('weight loss') || cleanGoal.contains('fat loss') || cleanGoal.contains('cut')) {
      // Rule: High-protein, lower-calorie foods
      final matches = catalog.where((food) {
        return food.protein >= 12.0 && food.calories <= 220.0;
      }).toList();

      if (matches.isNotEmpty) return matches;
      return catalog.where((food) => food.protein >= 10.0).toList();
    } else if (cleanGoal.contains('muscle') || cleanGoal.contains('gain') || cleanGoal.contains('bulk')) {
      // Rule: Higher protein & higher calorie options
      final matches = catalog.where((food) {
        return food.protein >= 18.0 || food.calories >= 200.0;
      }).toList();

      if (matches.isNotEmpty) return matches;
      return catalog;
    } else {
      // Maintenance / Health: Balanced macros & fiber
      return catalog.where((food) => food.fiber >= 1.0 || food.protein >= 10.0).toList();
    }
  }

  /// Recommends meal types based on current time of day.
  static String inferDefaultMealSlot([DateTime? dateTime]) {
    final time = dateTime ?? DateTime.now();
    final hour = time.hour;

    if (hour >= 5 && hour < 11) {
      return 'Breakfast';
    } else if (hour >= 11 && hour < 16) {
      return 'Lunch';
    } else if (hour >= 16 && hour < 21) {
      return 'Dinner';
    } else {
      return 'Snack';
    }
  }

  /// Gets smart food suggestions tailored for the specified meal slot.
  static List<FoodItem> getMealSlotSuggestions(String mealSlot) {
    final catalog = FoodCatalog.defaultFoods;
    final slot = mealSlot.toLowerCase();

    if (slot.contains('breakfast')) {
      return catalog.where((f) => f.name.contains('Egg') || f.name.contains('Oat') || f.name.contains('Toast')).toList();
    } else if (slot.contains('lunch') || slot.contains('dinner')) {
      return catalog.where((f) => f.name.contains('Chicken') || f.name.contains('Salmon') || f.name.contains('Rice')).toList();
    } else {
      return catalog.where((f) => f.name.contains('Fruit') || f.name.contains('Nut') || f.name.contains('Yogurt')).toList();
    }
  }
}
