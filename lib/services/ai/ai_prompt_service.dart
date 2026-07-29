import '../../models/ai_user_context.dart';
import 'ai_cache_service.dart';
import 'ai_prompt_templates.dart';

class AIPromptService {
  AIPromptService._();

  /// 1. Nutrition Advice Prompt
  /// Analyzes today's meals and suggests improvements.
  static String buildNutritionAdvicePrompt(AIUserContext context) {
    final memoKey = 'prompt_nutrition_advice_${context.goal}_${context.caloriesConsumedToday.round()}';
    final cached = aiCacheService.getMemoizedPrompt(memoKey);
    if (cached != null) return cached;

    final generated = AIPromptTemplates.nutritionAdviceTemplate
        .replaceAll('{USER_CONTEXT}', context.toSystemPrompt());
    aiCacheService.memoizePrompt(memoKey, generated);
    return generated;
  }

  /// 2. Meal Planning Prompt
  /// Creates a high-protein, balanced meal plan.
  static String buildMealPlanPrompt(
    AIUserContext context, {
    double? customTargetCalories,
    bool isHighProtein = true,
  }) {
    final targetCals = customTargetCalories ?? context.targetCalories;
    final allergiesStr = context.allergies.isEmpty ? 'None' : context.allergies.join(', ');

    return AIPromptTemplates.mealPlanningTemplate
        .replaceAll('{USER_CONTEXT}', context.toSystemPrompt())
        .replaceAll('{TARGET_CALORIES}', targetCals.round().toString())
        .replaceAll('{ALLERGIES}', allergiesStr);
  }

  /// 3. Weight Loss Prompt
  /// Recommends dinner under 500 calories (or custom max calories).
  static String buildWeightLossDinnerPrompt(
    AIUserContext context, {
    double maxCalories = 500,
  }) {
    final allergiesStr = context.allergies.isEmpty ? 'None' : context.allergies.join(', ');

    return AIPromptTemplates.weightLossDinnerTemplate
        .replaceAll('{USER_CONTEXT}', context.toSystemPrompt())
        .replaceAll('{MAX_CALORIES}', maxCalories.round().toString())
        .replaceAll('{ALLERGIES}', allergiesStr);
  }

  /// 4. Muscle Gain Prompt
  /// Suggests foods & snacks to increase protein intake.
  static String buildMuscleGainPrompt(AIUserContext context) {
    return AIPromptTemplates.muscleGainProteinTemplate
        .replaceAll('{USER_CONTEXT}', context.toSystemPrompt())
        .replaceAll('{WORKOUT_SUMMARY}', context.workoutSummary);
  }

  /// 5. Healthy Food Swap Prompt
  /// Suggests smart food alternatives for a target dish.
  static String buildHealthySwapPrompt(String targetFood, AIUserContext context) {
    final prefsStr = context.foodPreferences.isEmpty ? 'General' : context.foodPreferences.join(', ');

    return AIPromptTemplates.healthySwapTemplate
        .replaceAll('{USER_CONTEXT}', context.toSystemPrompt())
        .replaceAll('{TARGET_FOOD}', targetFood)
        .replaceAll('{PREFERENCES}', prefsStr);
  }

  /// 6. Custom Enriched Prompt Builder
  static String buildCustomQueryPrompt(String userQuery, AIUserContext context) {
    return '''
${context.toSystemPrompt()}

[USER QUERY]
$userQuery
''';
  }
}
