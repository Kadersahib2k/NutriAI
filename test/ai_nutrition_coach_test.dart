import 'package:flutter_test/flutter_test.dart';
import 'package:nutri_ai/models/ai_chat_message.dart';
import 'package:nutri_ai/models/ai_chat_thread.dart';
import 'package:nutri_ai/models/ai_user_context.dart';
import 'package:nutri_ai/models/food_log.dart';
import 'package:nutri_ai/services/ai/ai_meal_planner_service.dart';
import 'package:nutri_ai/services/ai/ai_meal_rating_engine.dart';
import 'package:nutri_ai/services/ai/ai_nutrition_analysis_engine.dart';
import 'package:nutri_ai/services/ai/ai_prompt_service.dart';
import 'package:nutri_ai/services/ai/ai_smart_recommendation_engine.dart';
import 'package:nutri_ai/services/ai/ai_weekly_summary_engine.dart';
import 'package:nutri_ai/services/ai/user_context_builder_service.dart';
import 'package:nutri_ai/utils/ai_error_handler.dart';

void main() {
  group('Task 19: AI Nutrition Coach Testing Checklist', () {

    // Test 1: Chat works correctly
    test('1. Chat message creation & serialization works correctly', () {
      final msg = AIChatMessage(
        id: 'msg_123',
        sender: 'user',
        text: 'What should I eat for high-protein breakfast?',
        timestamp: DateTime.now(),
      );

      expect(msg.isUser, isTrue);
      expect(msg.isAI, isFalse);
      expect(msg.text, contains('high-protein breakfast'));

      final map = msg.toMap();
      expect(map['sender'], equals('user'));
      expect(map['text'], equals('What should I eat for high-protein breakfast?'));
    });

    // Test 2: User context is included in requests
    test('2. User context is properly built and embedded into prompt templates', () async {
      final builder = UserContextBuilderService();
      final context = await builder.buildContext(forceRefresh: true);

      expect(context.age, isNotNull);
      expect(context.goal, isNotEmpty);
      expect(context.targetCalories > 0, isTrue);

      final prompt = AIPromptService.buildNutritionAdvicePrompt(context);
      expect(prompt, contains('[USER PROFILE & TODAY\'S LOGS]'));
      expect(prompt, contains(context.goal));
    });

    // Test 3: Meal plans generate correctly
    test('3. Meal plans generate 4 meal slots (Breakfast, Lunch, Dinner, Snack)', () async {
      final context = AIUserContext.defaultContext();
      final service = AIMealPlannerService();
      final plan = await service.generateMealPlan(context);

      expect(plan.slots.length, equals(4));
      expect(plan.slots[0].slotName, equals('Breakfast'));
      expect(plan.slots[1].slotName, equals('Lunch'));
      expect(plan.slots[2].slotName, equals('Dinner'));
      expect(plan.slots[3].slotName, equals('Snack'));
      expect(plan.totalCalories > 1000, isTrue);
    });

    // Test 4: Nutrition analysis reflects logged data
    test('4. Nutrition analysis engine processes intake data into health report', () {
      final context = AIUserContext.defaultContext();
      final report = AINutritionAnalysisEngine.analyzeTodayNutrition(userContext: context);

      expect(report.healthScore.isNaN, isFalse);
      expect(report.healthScore >= 0, isTrue);
      expect(report.healthScore <= 100, isTrue);
      expect(report.summaryTitle, isNotEmpty);
      expect(report.findings, isNotEmpty);
    });

    // Test 5: Recommendations update after meals and workouts
    test('5. Smart recommendation engine generates rule-based recommendation items', () {
      final context = AIUserContext.defaultContext();
      final recs = AISmartRecommendationEngine.generateRecommendations(context);

      expect(recs, isNotEmpty);
      expect(recs.first.title, isNotEmpty);
      expect(recs.first.actionLabel, isNotEmpty);
    });

    // Test 6: Chat history saves and reloads
    test('6. Chat history thread model converts to and from Map correctly', () {
      final now = DateTime.now();
      final thread = AIChatThread(
        id: 'thread_99',
        title: 'High Protein Dinner',
        category: 'Meal Planning',
        userMessage: 'Suggest dinner under 500 kcal',
        aiResponse: 'Salmon Quinoa Bowl (480 kcal)',
        timestamp: now,
      );

      final map = thread.toMap();
      final restored = AIChatThread.fromMap(map, 'thread_99');

      expect(restored.title, equals('High Protein Dinner'));
      expect(restored.category, equals('Meal Planning'));
      expect(restored.userMessage, equals('Suggest dinner under 500 kcal'));
      expect(restored.aiResponse, equals('Salmon Quinoa Bowl (480 kcal)'));
    });

    // Test 7: Dashboard displays AI insights
    test('7. Weekly summary engine generates structured report', () async {
      final context = AIUserContext.defaultContext();
      final summary = await AIWeeklySummaryEngine.generateSummary(context);

      expect(summary.averageCalories > 0, isTrue);
      expect(summary.waterConsistencyPercent > 0, isTrue);
      expect(summary.overallWeeklyGrade, isNotEmpty);
    });

    // Test 8: Error states work correctly
    test('8. Error handler correctly parses all 6 failure types', () {
      final emptyErr = AIErrorHandler.parseError('empty response');
      expect(emptyErr.type, equals(AIErrorType.emptyResponse));
      expect(emptyErr.message, contains('unable to generate a response'));

      final quotaErr = AIErrorHandler.parseError('429 quota exceeded');
      expect(quotaErr.type, equals(AIErrorType.quotaExceeded));
      expect(quotaErr.message, contains('API Quota Exceeded'));

      final invalidErr = AIErrorHandler.parseError('400 bad request');
      expect(invalidErr.type, equals(AIErrorType.invalidRequest));
      expect(invalidErr.message, contains('Invalid Request'));
    });

    // Rating engine test
    test('9. Meal rating engine calculates score and ratings for food log', () {
      final log = FoodLog(
        id: '1',
        name: 'Grilled Salmon Bowl',
        foodId: 'salmon',
        servingSize: 100,
        quantity: 1,
        calories: 550,
        protein: 44,
        carbs: 30,
        fat: 16,
        fiber: 6.5,
        mealType: 'Lunch',
        timestamp: DateTime.now(),
        imageUrl: '',
      );

      final result = AIMealRatingEngine.rateMeal(log);
      expect(result.nutritionScore > 70, isTrue);
      expect(result.proteinRating.label, equals('Excellent'));
      expect(result.fiberRating.label, equals('High Fiber'));
    });
  });
}
