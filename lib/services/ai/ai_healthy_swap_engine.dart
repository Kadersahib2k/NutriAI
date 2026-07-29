import '../../models/ai_user_context.dart';

class FoodSwapItem {
  final String name;
  final double calories;
  final double protein;
  final double carbs;
  final double fat;
  final double fiber;
  final double sugar;
  final String imageEmoji;

  FoodSwapItem({
    required this.name,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.fiber,
    required this.sugar,
    required this.imageEmoji,
  });
}

class FoodSwap {
  final String id;
  final FoodSwapItem original;
  final FoodSwapItem replacement;
  final String category;
  final String goalReason;

  FoodSwap({
    required this.id,
    required this.original,
    required this.replacement,
    required this.category,
    required this.goalReason,
  });

  double get calorieSavings => original.calories - replacement.calories;
  double get proteinDelta => replacement.protein - original.protein;
  double get fiberDelta => replacement.fiber - original.fiber;
  double get sugarSaved => original.sugar - replacement.sugar;
}

class AIHealthySwapEngine {
  AIHealthySwapEngine._();

  /// Default catalog of curated, goal-optimized healthy food swaps
  static List<FoodSwap> getGoalTailoredSwaps(AIUserContext context) {
    final goal = context.goal.toLowerCase();

    final defaultSwaps = [
      // Swap 1: White Rice -> Brown Rice / Quinoa
      FoodSwap(
        id: 'swap_rice',
        original: FoodSwapItem(
          name: 'White Rice',
          calories: 205,
          protein: 4.2,
          carbs: 45.0,
          fat: 0.4,
          fiber: 0.6,
          sugar: 0.1,
          imageEmoji: '🍚',
        ),
        replacement: FoodSwapItem(
          name: 'Brown Rice & Quinoa',
          calories: 160,
          protein: 6.5,
          carbs: 32.0,
          fat: 1.8,
          fiber: 4.5,
          sugar: 0.2,
          imageEmoji: '🌾',
        ),
        category: 'Grains & Carbs',
        goalReason: goal.contains('loss')
            ? 'Saves 45 kcal and provides 7x more dietary fiber for longer satiety.'
            : 'Slower-digesting complex carbs sustain steady energy for workouts.',
      ),

      // Swap 2: Soft Drink -> Fresh Fruit Juice / Sparkling Lime
      FoodSwap(
        id: 'swap_soda',
        original: FoodSwapItem(
          name: 'Soft Drink (Cola)',
          calories: 150,
          protein: 0.0,
          carbs: 39.0,
          fat: 0.0,
          fiber: 0.0,
          sugar: 39.0,
          imageEmoji: '🥤',
        ),
        replacement: FoodSwapItem(
          name: 'Fresh Citrus Infused Water',
          calories: 15,
          protein: 0.2,
          carbs: 3.5,
          fat: 0.0,
          fiber: 0.5,
          sugar: 1.2,
          imageEmoji: '🍹',
        ),
        category: 'Beverages',
        goalReason: 'Eliminates 37.8g added sugar and prevents insulin spikes.',
      ),

      // Swap 3: Fried Chicken -> Grilled Chicken
      FoodSwap(
        id: 'swap_chicken',
        original: FoodSwapItem(
          name: 'Fried Chicken',
          calories: 380,
          protein: 26.0,
          carbs: 18.0,
          fat: 22.0,
          fiber: 0.2,
          sugar: 0.5,
          imageEmoji: '🍗',
        ),
        replacement: FoodSwapItem(
          name: 'Grilled Herb Chicken Breast',
          calories: 220,
          protein: 44.0,
          carbs: 0.0,
          fat: 5.0,
          fiber: 0.0,
          sugar: 0.0,
          imageEmoji: '🥩',
        ),
        category: 'Proteins',
        goalReason: goal.contains('muscle')
            ? 'Boosts protein by +18g while cutting 17g unnecessary saturated fat.'
            : 'Cuts 160 kcal and eliminates heavy fried oils.',
      ),

      // Swap 4: Potato Chips -> Air-Popped Popcorn / Kale Chips
      FoodSwap(
        id: 'swap_chips',
        original: FoodSwapItem(
          name: 'Potato Chips',
          calories: 280,
          protein: 3.0,
          carbs: 28.0,
          fat: 18.0,
          fiber: 1.2,
          sugar: 0.5,
          imageEmoji: '🥔',
        ),
        replacement: FoodSwapItem(
          name: 'Air-Popped Sea Salt Popcorn',
          calories: 110,
          protein: 4.0,
          carbs: 20.0,
          fat: 1.5,
          fiber: 4.0,
          sugar: 0.2,
          imageEmoji: '🍿',
        ),
        category: 'Snacks',
        goalReason: 'Cuts calories by over 60% while giving a satisfying crunch.',
      ),

      // Swap 5: Milk Chocolate -> 85% Dark Chocolate
      FoodSwap(
        id: 'swap_chocolate',
        original: FoodSwapItem(
          name: 'Milk Chocolate Bar',
          calories: 240,
          protein: 3.0,
          carbs: 28.0,
          fat: 13.0,
          fiber: 1.0,
          sugar: 24.0,
          imageEmoji: '🍫',
        ),
        replacement: FoodSwapItem(
          name: '85% Dark Chocolate (2 squares)',
          calories: 120,
          protein: 2.5,
          carbs: 8.0,
          fat: 9.0,
          fiber: 3.5,
          sugar: 3.0,
          imageEmoji: '☕',
        ),
        category: 'Sweets',
        goalReason: 'Reduces sugar by 21g and delivers powerful heart-healthy antioxidants.',
      ),
    ];

    return defaultSwaps;
  }

  /// Search or filter swaps matching a user query (e.g., "rice", "chicken", "soda")
  static List<FoodSwap> searchSwaps(String query, AIUserContext context) {
    final swaps = getGoalTailoredSwaps(context);
    final cleanQuery = query.toLowerCase().trim();

    if (cleanQuery.isEmpty) return swaps;

    return swaps.where((swap) {
      return swap.original.name.toLowerCase().contains(cleanQuery) ||
          swap.replacement.name.toLowerCase().contains(cleanQuery) ||
          swap.category.toLowerCase().contains(cleanQuery);
    }).toList();
  }
}
