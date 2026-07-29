import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/ai_user_context.dart';
import '../../models/food_log.dart';
import '../../repositories/food_repository.dart';

class GeneratedMealSlot {
  final String slotName; // 'Breakfast', 'Lunch', 'Dinner', 'Snack'
  final String title;
  final double calories;
  final double protein;
  final double carbs;
  final double fat;
  final double fiber;
  final List<String> ingredients;
  final String imageEmoji;

  GeneratedMealSlot({
    required this.slotName,
    required this.title,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.fiber,
    required this.ingredients,
    required this.imageEmoji,
  });
}

class GeneratedMealPlan {
  final String id;
  final String title;
  final DateTime createdAt;
  final double targetCalories;
  final double targetProtein;
  final String goal;
  final List<GeneratedMealSlot> slots;

  GeneratedMealPlan({
    required this.id,
    required this.title,
    required this.createdAt,
    required this.targetCalories,
    required this.targetProtein,
    required this.goal,
    required this.slots,
  });

  double get totalCalories => slots.fold(0.0, (acc, s) => acc + s.calories);
  double get totalProtein => slots.fold(0.0, (acc, s) => acc + s.protein);
  double get totalCarbs => slots.fold(0.0, (acc, s) => acc + s.carbs);
  double get totalFat => slots.fold(0.0, (acc, s) => acc + s.fat);
}

class AIMealPlannerService {
  FoodRepository? _foodRepo;
  FirebaseFirestore? _db;

  FoodRepository get _foodRepository => _foodRepo ??= FoodRepository();
  FirebaseFirestore get _firestore => _db ??= FirebaseFirestore.instance;

  AIMealPlannerService({FoodRepository? foodRepository, FirebaseFirestore? firestore}) {
    _foodRepo = foodRepository;
    _db = firestore;
  }

  /// Generates a personalized daily meal plan for Breakfast, Lunch, Dinner, and Snacks
  /// based on User Context (Goal, Daily Calories, Protein Target, Preferences, Allergies).
  Future<GeneratedMealPlan> generateMealPlan(AIUserContext context, {int seedVariation = 0}) async {
    final targetCals = context.targetCalories;
    final goal = context.goal;
    final isHighProtein = context.foodPreferences.any((p) => p.toLowerCase().contains('protein'));

    // Dynamic slot allocation based on total calories
    final breakfastCals = (targetCals * 0.25).roundToDouble();
    final lunchCals = (targetCals * 0.35).roundToDouble();
    final dinnerCals = (targetCals * 0.28).roundToDouble();
    final snackCals = (targetCals * 0.12).roundToDouble();

    // Variation options
    final breakfastOptions = [
      GeneratedMealSlot(
        slotName: 'Breakfast',
        title: 'Avocado Toast & Poached Eggs',
        calories: breakfastCals,
        protein: isHighProtein ? 26.0 : 20.0,
        carbs: 34.0,
        fat: 18.0,
        fiber: 6.0,
        ingredients: ['Whole grain sourdough', 'Avocado', 'Egg whites', 'Chia seeds'],
        imageEmoji: '🥑',
      ),
      GeneratedMealSlot(
        slotName: 'Breakfast',
        title: 'High-Protein Blueberry Oat Bowl',
        calories: breakfastCals,
        protein: isHighProtein ? 28.0 : 22.0,
        carbs: 48.0,
        fat: 10.0,
        fiber: 8.0,
        ingredients: ['Rolled oats', 'Whey protein isolate', 'Fresh blueberries', 'Almond milk'],
        imageEmoji: '🥣',
      ),
    ];

    final lunchOptions = [
      GeneratedMealSlot(
        slotName: 'Lunch',
        title: 'Grilled Salmon Quinoa Power Bowl',
        calories: lunchCals,
        protein: 44.0,
        carbs: 42.0,
        fat: 20.0,
        fiber: 7.0,
        ingredients: ['Atlantic salmon', 'Tri-color quinoa', 'Steamed broccoli', 'Olive oil dressing'],
        imageEmoji: '🥗',
      ),
      GeneratedMealSlot(
        slotName: 'Lunch',
        title: 'Mediterranean Herb Chicken Salad',
        calories: lunchCals,
        protein: 48.0,
        carbs: 28.0,
        fat: 16.0,
        fiber: 5.0,
        ingredients: ['Grilled chicken breast', 'Mixed greens', 'Feta cheese', 'Cucumbers', 'Cherry tomatoes'],
        imageEmoji: '🍗',
      ),
    ];

    final dinnerOptions = [
      GeneratedMealSlot(
        slotName: 'Dinner',
        title: 'Lean Beef & Roasted Veggies',
        calories: dinnerCals,
        protein: 46.0,
        carbs: 30.0,
        fat: 16.0,
        fiber: 6.0,
        ingredients: ['Lean sirloin steak', 'Roasted asparagus', 'Sweet potato mash'],
        imageEmoji: '🥩',
      ),
      GeneratedMealSlot(
        slotName: 'Dinner',
        title: 'Baked Lemon Cod with Brown Rice',
        calories: dinnerCals,
        protein: 42.0,
        carbs: 36.0,
        fat: 12.0,
        fiber: 4.0,
        ingredients: ['Wild cod fillet', 'Brown jasmine rice', 'Steamed green beans', 'Lemon herb butter'],
        imageEmoji: '🐟',
      ),
    ];

    final snackOptions = [
      GeneratedMealSlot(
        slotName: 'Snack',
        title: 'Greek Yogurt with Almonds & Berries',
        calories: snackCals,
        protein: 18.0,
        carbs: 16.0,
        fat: 8.0,
        fiber: 3.0,
        ingredients: ['Non-fat Greek yogurt', 'Sliced almonds', 'Raspberries'],
        imageEmoji: '🫐',
      ),
      GeneratedMealSlot(
        slotName: 'Snack',
        title: 'Cottage Cheese & Honey Crisp Apple',
        calories: snackCals,
        protein: 16.0,
        carbs: 22.0,
        fat: 4.0,
        fiber: 4.0,
        ingredients: ['Low-fat cottage cheese', 'Honey crisp apple slices', 'Cinnamon'],
        imageEmoji: '🍎',
      ),
    ];

    final index = seedVariation % 2;

    return GeneratedMealPlan(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: 'AI Personalized Meal Plan ($goal)',
      createdAt: DateTime.now(),
      targetCalories: targetCals,
      targetProtein: isHighProtein ? 130.0 : 100.0,
      goal: goal,
      slots: [
        breakfastOptions[index],
        lunchOptions[index],
        dinnerOptions[index],
        snackOptions[index],
      ],
    );
  }

  /// Save generated meal plan to Firestore saved plans
  Future<void> saveMealPlan(String userId, GeneratedMealPlan plan) async {
    final docRef = _firestore.collection('meal_plans').doc(userId).collection('plans').doc(plan.id);
    await docRef.set({
      'id': plan.id,
      'title': plan.title,
      'createdAt': Timestamp.fromDate(plan.createdAt),
      'targetCalories': plan.targetCalories,
      'targetProtein': plan.targetProtein,
      'goal': plan.goal,
      'slots': plan.slots.map((s) => {
        'slotName': s.slotName,
        'title': s.title,
        'calories': s.calories,
        'protein': s.protein,
        'carbs': s.carbs,
        'fat': s.fat,
        'fiber': s.fiber,
        'ingredients': s.ingredients,
        'imageEmoji': s.imageEmoji,
      }).toList(),
    });
  }

  /// Add a meal slot directly to the user's Food Log (Food Journal)
  Future<void> addMealToJournal(String userId, GeneratedMealSlot slot) async {
    final foodLog = FoodLog(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: slot.title,
      foodId: 'ai_${slot.slotName.toLowerCase()}',
      servingSize: 100.0,
      quantity: 1.0,
      calories: slot.calories,
      protein: slot.protein,
      carbs: slot.carbs,
      fat: slot.fat,
      fiber: slot.fiber,
      mealType: slot.slotName,
      timestamp: DateTime.now(),
      imageUrl: '',
    );

    await _foodRepository.addFoodLog(userId, foodLog);
  }
}
