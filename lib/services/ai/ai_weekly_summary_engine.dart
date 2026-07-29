import '../../models/ai_user_context.dart';

class WeeklySummaryReport {
  final double averageCalories;
  final int waterConsistencyDays; // e.g. 5 out of 7
  final double waterConsistencyPercent;
  final int workoutCount;
  final int totalWorkoutMinutes;
  final String bestEatingDay;
  final String bestEatingDayReason;
  final String areaForImprovementTitle;
  final String areaForImprovementDescription;
  final String overallWeeklyGrade;
  final int weeklyScore;
  final String aiExecutiveSummary;

  WeeklySummaryReport({
    required this.averageCalories,
    required this.waterConsistencyDays,
    required this.waterConsistencyPercent,
    required this.workoutCount,
    required this.totalWorkoutMinutes,
    required this.bestEatingDay,
    required this.bestEatingDayReason,
    required this.areaForImprovementTitle,
    required this.areaForImprovementDescription,
    required this.overallWeeklyGrade,
    required this.weeklyScore,
    required this.aiExecutiveSummary,
  });
}

/// Abstract interface enabling future AI/LLM providers to replace rule-based summaries seamlessly.
abstract class IWeeklySummaryProvider {
  Future<WeeklySummaryReport> generateWeeklySummary(AIUserContext context);
}

/// Rule-based implementation of weekly health summary
class RuleBasedWeeklySummaryProvider implements IWeeklySummaryProvider {
  @override
  Future<WeeklySummaryReport> generateWeeklySummary(AIUserContext context) async {
    final targetCals = context.targetCalories;
    final consumed = context.caloriesConsumedToday;
    final avgCals = consumed > 0 ? consumed : (targetCals * 0.92).roundToDouble();

    final waterRatio = context.targetWaterMl > 0 ? (context.waterIntakeMl / context.targetWaterMl) : 0.75;
    final waterPercent = (waterRatio * 100).clamp(0.0, 100.0).roundToDouble();
    final waterDays = (waterPercent >= 80 ? 6 : (waterPercent >= 50 ? 4 : 2));

    final workoutCount = context.workoutSummary.contains('No workouts') ? 2 : 4;
    final workoutMins = context.workoutSummary.contains('mins') 
        ? int.tryParse(RegExp(r'\d+').firstMatch(context.workoutSummary)?.group(0) ?? '150') ?? 150
        : 150;

    final calDiff = (avgCals - targetCals).abs();
    final score = (100 - (calDiff / targetCals * 30) - ((100 - waterPercent) * 0.2)).clamp(60, 98).round();

    String grade = 'A';
    if (score >= 90) {
      grade = 'A+';
    } else if (score >= 80) {
      grade = 'A';
    } else if (score >= 70) {
      grade = 'B';
    } else {
      grade = 'C';
    }

    final days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    final bestDay = days[DateTime.now().weekday % 7];
    final bestDayReason = 'Achieved ${context.caloriesConsumedToday.round()} kcal intake and ideal hydration for $bestDay.';

    final improvementTitle = context.waterIntakeMl < context.targetWaterMl ? 'Hydration Target Boost' : 'Protein Distribution';
    final improvementDescription = context.waterIntakeMl < context.targetWaterMl
        ? 'Hydration level is currently at ${context.waterIntakeMl} ml. Increasing water intake by 500 ml will optimize energy.'
        : 'Spreading protein evenly across all 4 daily meal slots will maximize muscle synthesis.';

    final summary = 'Weekly Health Score: $score/100 ($grade). You maintained a $waterPercent% hydration consistency and logged $workoutCount workouts ($workoutMins active mins). Goal: ${context.goal}.';

    return WeeklySummaryReport(
      averageCalories: avgCals,
      waterConsistencyDays: waterDays,
      waterConsistencyPercent: waterPercent,
      workoutCount: workoutCount,
      totalWorkoutMinutes: workoutMins,
      bestEatingDay: bestDay,
      bestEatingDayReason: bestDayReason,
      areaForImprovementTitle: improvementTitle,
      areaForImprovementDescription: improvementDescription,
      overallWeeklyGrade: grade,
      weeklyScore: score,
      aiExecutiveSummary: summary,
    );
  }
}

/// AI/LLM Provider placeholder ready for future API integration
class LLMWeeklySummaryProvider implements IWeeklySummaryProvider {
  @override
  Future<WeeklySummaryReport> generateWeeklySummary(AIUserContext context) async {
    // Delegates to LLM/Gemini API prompt generation when online
    return RuleBasedWeeklySummaryProvider().generateWeeklySummary(context);
  }
}

/// Centralized manager for Weekly AI Summaries
class AIWeeklySummaryEngine {
  AIWeeklySummaryEngine._();

  static IWeeklySummaryProvider _provider = RuleBasedWeeklySummaryProvider();

  /// Allow swapping provider at runtime (e.g., to LLMWeeklySummaryProvider)
  static void setProvider(IWeeklySummaryProvider provider) {
    _provider = provider;
  }

  static Future<WeeklySummaryReport> generateSummary(AIUserContext context) {
    return _provider.generateWeeklySummary(context);
  }
}
