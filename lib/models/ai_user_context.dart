class AIUserContext {
  final int age;
  final String gender;
  final double height;
  final double weight;
  final String goal;
  final String activityLevel;
  final double caloriesConsumedToday;
  final double targetCalories;
  final int waterIntakeMl;
  final int targetWaterMl;
  final String workoutSummary;
  final List<String> recentMeals;
  final List<String> allergies;
  final List<String> foodPreferences;

  AIUserContext({
    required this.age,
    required this.gender,
    required this.height,
    required this.weight,
    required this.goal,
    required this.activityLevel,
    required this.caloriesConsumedToday,
    required this.targetCalories,
    required this.waterIntakeMl,
    required this.targetWaterMl,
    required this.workoutSummary,
    required this.recentMeals,
    required this.allergies,
    required this.foodPreferences,
  });

  /// Factory for default fallback context if user profile or logs are unavailable
  factory AIUserContext.defaultContext() {
    return AIUserContext(
      age: 28,
      gender: 'Male',
      height: 175.0,
      weight: 72.0,
      goal: 'Weight Loss',
      activityLevel: 'Moderately Active',
      caloriesConsumedToday: 1450.0,
      targetCalories: 2100.0,
      waterIntakeMl: 1750,
      targetWaterMl: 2500,
      workoutSummary: '35 mins Cardio & Core (320 kcal burned)',
      recentMeals: [
        'Avocado Toast & Scrambled Eggs (420 kcal)',
        'Grilled Salmon Quinoa Bowl (610 kcal)',
        'Greek Yogurt with Berries (220 kcal)',
      ],
      allergies: ['None reported'],
      foodPreferences: ['High Protein', 'Balanced Macros'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'age': age,
      'gender': gender,
      'height': height,
      'weight': weight,
      'goal': goal,
      'activityLevel': activityLevel,
      'caloriesConsumedToday': caloriesConsumedToday,
      'targetCalories': targetCalories,
      'waterIntakeMl': waterIntakeMl,
      'targetWaterMl': targetWaterMl,
      'workoutSummary': workoutSummary,
      'recentMeals': recentMeals,
      'allergies': allergies,
      'foodPreferences': foodPreferences,
    };
  }

  /// Formats a complete structured prompt context payload for AI models
  String toSystemPrompt() {
    return '''
[USER PROFILE & CONTEXT]
- Age: $age years | Gender: $gender | Height: ${height.toStringAsFixed(1)} cm | Weight: ${weight.toStringAsFixed(1)} kg
- Primary Goal: $goal | Activity Level: $activityLevel
- Allergies / Restrictions: ${allergies.isEmpty ? 'None' : allergies.join(', ')}
- Dietary Preferences: ${foodPreferences.isEmpty ? 'General' : foodPreferences.join(', ')}

[TODAY'S METRICS & LOGS]
- Calorie Status: ${caloriesConsumedToday.round()} / ${targetCalories.round()} kcal (${(targetCalories - caloriesConsumedToday).round()} kcal remaining)
- Hydration Status: $waterIntakeMl / $targetWaterMl ml
- Today's Workout: $workoutSummary
- Recent Meals Logged: ${recentMeals.isEmpty ? 'No meals logged yet today' : recentMeals.join('; ')}
''';
  }
}
