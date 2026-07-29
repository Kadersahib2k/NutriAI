enum AIPromptCategory {
  nutritionAdvice,
  mealPlanning,
  weightLoss,
  muscleGain,
  healthySwap,
  hydrationRecovery,
}

class AIPromptTemplates {
  AIPromptTemplates._();

  // --- Category Labels & Descriptions ---
  static String getCategoryTitle(AIPromptCategory category) {
    switch (category) {
      case AIPromptCategory.nutritionAdvice:
        return 'Nutrition Advice';
      case AIPromptCategory.mealPlanning:
        return 'Meal Planning';
      case AIPromptCategory.weightLoss:
        return 'Weight Loss';
      case AIPromptCategory.muscleGain:
        return 'Muscle Gain';
      case AIPromptCategory.healthySwap:
        return 'Healthy Food Swaps';
      case AIPromptCategory.hydrationRecovery:
        return 'Hydration & Recovery';
    }
  }

  // --- 1. NUTRITION ADVICE TEMPLATE ---
  static const String nutritionAdviceTemplate = '''
Role: You are an expert AI Nutritionist & Health Coach.
Task: Analyze today's logged meals, macro distribution, and calorie balance.
Goal: Provide actionable nutrition advice, highlight any nutrient deficiencies or excess, and suggest 2-3 specific meal improvements.

[USER PROFILE & TODAY'S LOGS]
{USER_CONTEXT}

[INSTRUCTIONS]
1. Evaluate calorie intake vs daily target.
2. Check macro balance (Protein, Carbs, Fats).
3. Check for allergy or preference conflicts.
4. Give 3 quick, actionable recommendations for the rest of today.
''';

  // --- 2. MEAL PLANNING TEMPLATE ---
  static const String mealPlanningTemplate = '''
Role: You are a Personalized Meal Planning Specialist.
Task: Design a balanced, high-protein daily meal plan tailored to the user's target calories and dietary preferences.

[USER PROFILE & TODAY'S LOGS]
{USER_CONTEXT}

[INSTRUCTIONS]
1. Create a 4-slot meal plan (Breakfast, Lunch, Dinner, Snack).
2. Ensure total protein meets target goals.
3. Keep total calories within target range ({TARGET_CALORIES} kcal).
4. Strictly avoid user allergies: {ALLERGIES}.
5. Provide calorie & macro breakdown for each meal.
''';

  // --- 3. WEIGHT LOSS TEMPLATE ---
  static const String weightLossDinnerTemplate = '''
Role: You are a Low-Calorie & High-Satiety Culinary Expert.
Task: Recommend a delicious, satisfying dinner recipe under {MAX_CALORIES} calories designed for weight loss.

[USER PROFILE & TODAY'S LOGS]
{USER_CONTEXT}

[INSTRUCTIONS]
1. Recipe must be under {MAX_CALORIES} kcal.
2. Ensure high fiber and at least 30g protein for maximum satiety.
3. List key ingredients, simple preparation steps, and complete macro breakdown.
4. Respect allergies: {ALLERGIES}.
''';

  // --- 4. MUSCLE GAIN TEMPLATE ---
  static const String muscleGainProteinTemplate = '''
Role: You are a Sports Nutrition & Muscle Hypertrophy Specialist.
Task: Recommend high-protein foods, snacks, and meal timing strategy to increase protein intake and accelerate muscle recovery.

[USER PROFILE & TODAY'S LOGS]
{USER_CONTEXT}

[INSTRUCTIONS]
1. Calculate remaining protein needed today.
2. Suggest 4 high-protein food options (lean meats, dairy/plant protein, protein snacks).
3. Provide post-workout nutrient timing advice based on today's workout: {WORKOUT_SUMMARY}.
''';

  // --- 5. HEALTHY SWAP TEMPLATE ---
  static const String healthySwapTemplate = '''
Role: You are a Smart Food Swap & Ingredient Specialist.
Task: Provide healthier, lower-calorie, or higher-protein alternative food options for "{TARGET_FOOD}".

[USER PROFILE & TODAY'S LOGS]
{USER_CONTEXT}

[INSTRUCTIONS]
1. Suggest 3 healthier alternatives to "{TARGET_FOOD}".
2. Explain the caloric, macro, and health benefit of each swap.
3. Ensure swaps align with dietary preferences: {PREFERENCES}.
''';
}
