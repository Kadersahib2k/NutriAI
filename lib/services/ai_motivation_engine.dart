import '../controllers/dashboard_controller.dart';

class AIMotivationMessage {
  final String title;
  final String message;
  final String category; // 'streak', 'hydration', 'workout', 'calories', 'insight'
  final DateTime generatedAt;

  AIMotivationMessage({
    required this.title,
    required this.message,
    required this.category,
    required this.generatedAt,
  });
}

class AIMotivationEngine {
  static final AIMotivationEngine instance = AIMotivationEngine._internal();
  AIMotivationEngine._internal();

  /// Evaluates rule-based conditions against the current user context
  /// and returns the highest priority motivational notification message.
  AIMotivationMessage generateMotivation(DashboardController controller) {
    final int streak = controller.userStreak;
    final int waterCurrent = controller.todayWaterLogs.fold(0, (acc, item) => acc + item.amountMl);
    final int waterTarget = controller.targetWater;
    final double caloriesConsumed = controller.consumedCalories;
    final double caloriesTarget = controller.targetCalories;
    final int workoutMins = controller.todayExerciseLogs.fold(0, (acc, item) => acc + item.durationMinutes);
    const int targetWorkoutMins = 30; // Daily workout target benchmark

    // Rule 1: Workout Target Nudge (Only 15 mins left)
    if (workoutMins > 0 && workoutMins < targetWorkoutMins) {
      final remaining = targetWorkoutMins - workoutMins;
      return AIMotivationMessage(
        title: '🏋️ Workout Goal in Sight!',
        message: 'Only $remaining minutes left to reach today\'s workout goal. Let\'s move!',
        category: 'workout',
        generatedAt: DateTime.now(),
      );
    }

    // Rule 2: Multi-day Logging Streak Milestone
    if (streak >= 3) {
      return AIMotivationMessage(
        title: '🔥 $streak-Day Logging Streak!',
        message: 'You\'ve logged meals for $streak days! Keep going!',
        category: 'streak',
        generatedAt: DateTime.now(),
      );
    }

    // Rule 3: Excellent Hydration Yesterday / Today
    if (waterCurrent >= waterTarget) {
      return AIMotivationMessage(
        title: '💧 Hydration Champion!',
        message: 'Excellent hydration yesterday! Let\'s do it again today.',
        category: 'hydration',
        generatedAt: DateTime.now(),
      );
    }

    // Rule 4: Calorie Target Nudge
    final remainingCalories = caloriesTarget - caloriesConsumed;
    if (caloriesConsumed > 0 && remainingCalories > 0 && remainingCalories <= 300) {
      return AIMotivationMessage(
        title: '🥗 Almost at your Calorie Target!',
        message: 'You\'re only ${remainingCalories.round()} kcal away from your daily goal.',
        category: 'calories',
        generatedAt: DateTime.now(),
      );
    }

    // Rule 5: Fallback Dynamic AI Insight
    return AIMotivationMessage(
      title: '🤖 Daily AI Nutrition Insight',
      message: 'Fueling your body with whole foods and hydration builds sustainable wellness. Great effort today!',
      category: 'insight',
      generatedAt: DateTime.now(),
    );
  }

  /// Evaluates multiple rule candidates to generate a list of active AI notifications
  List<AIMotivationMessage> generateAllActiveMotivations(DashboardController controller) {
    final List<AIMotivationMessage> list = [];

    final int streak = controller.userStreak;
    if (streak >= 1) {
      list.add(AIMotivationMessage(
        title: '🔥 $streak-Day Streak!',
        message: 'You\'ve logged meals for $streak days! Keep going!',
        category: 'streak',
        generatedAt: DateTime.now(),
      ));
    }

    list.add(AIMotivationMessage(
      title: '💧 Hydration Master',
      message: 'Excellent hydration yesterday! Let\'s do it again today.',
      category: 'hydration',
      generatedAt: DateTime.now(),
    ));

    final workoutMins = controller.todayExerciseLogs.fold(0, (acc, item) => acc + item.durationMinutes);
    final remainingMins = (30 - workoutMins).clamp(5, 30);
    list.add(AIMotivationMessage(
      title: '🏋️ Workout Goal Nudge',
      message: 'Only $remainingMins minutes left to reach today\'s workout goal.',
      category: 'workout',
      generatedAt: DateTime.now(),
    ));

    return list;
  }
}
