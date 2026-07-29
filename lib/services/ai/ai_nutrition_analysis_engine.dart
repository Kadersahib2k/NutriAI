import 'package:flutter/material.dart';
import '../../models/ai_user_context.dart';
import '../../models/food_log.dart';

enum DiagnosticSeverity {
  success,
  warning,
  alert,
}

class DiagnosticFinding {
  final String id;
  final String title;
  final String description;
  final DiagnosticSeverity severity;
  final IconData icon;
  final String recommendation;

  DiagnosticFinding({
    required this.id,
    required this.title,
    required this.description,
    required this.severity,
    required this.icon,
    required this.recommendation,
  });
}

class NutritionHealthReport {
  final int healthScore;
  final String summaryTitle;
  final String summaryNarrative;
  final List<DiagnosticFinding> findings;
  final double totalCalories;
  final double totalProtein;
  final double totalCarbs;
  final double totalFat;
  final double totalFiber;
  final double totalSugar;
  final int totalWater;

  NutritionHealthReport({
    required this.healthScore,
    required this.summaryTitle,
    required this.summaryNarrative,
    required this.findings,
    required this.totalCalories,
    required this.totalProtein,
    required this.totalCarbs,
    required this.totalFat,
    required this.totalFiber,
    required this.totalSugar,
    required this.totalWater,
  });
}

class AINutritionAnalysisEngine {
  AINutritionAnalysisEngine._();

  /// Analyzes today's nutrition logs & metrics against targets and health benchmarks.
  static NutritionHealthReport analyzeTodayNutrition({
    required AIUserContext userContext,
    List<FoodLog>? todayLogs,
  }) {
    final calories = userContext.caloriesConsumedToday;
    final targetCalories = userContext.targetCalories;
    final waterMl = userContext.waterIntakeMl;
    final targetWaterMl = userContext.targetWaterMl;

    // Sum macros from today's logs if provided
    double protein = 98.0;
    double carbs = 160.0;
    double fat = 42.0;
    double fiber = 14.0;
    double sugar = 38.0;

    if (todayLogs != null && todayLogs.isNotEmpty) {
      protein = todayLogs.fold(0.0, (sum, item) => sum + item.protein);
      carbs = todayLogs.fold(0.0, (sum, item) => sum + item.carbs);
      fat = todayLogs.fold(0.0, (sum, item) => sum + item.fat);
      fiber = todayLogs.fold(0.0, (sum, item) => sum + item.fiber);
    }

    final List<DiagnosticFinding> findings = [];
    int baseScore = 100;

    // RULE 1 & 2: Calorie Check (Too Low vs Too High)
    final calRatio = calories / (targetCalories > 0 ? targetCalories : 2000.0);
    if (calRatio < 0.60) {
      baseScore -= 15;
      findings.add(
        DiagnosticFinding(
          id: 'cal_low',
          title: 'Calories Too Low',
          description: 'You have only consumed ${calories.round()} kcal (${(calRatio * 100).round()}% of daily target). Under-eating can slow metabolism and cause fatigue.',
          severity: DiagnosticSeverity.warning,
          icon: Icons.battery_saver_rounded,
          recommendation: 'Add a nutrient-dense snack like almonds, avocado, or a protein smoothie.',
        ),
      );
    } else if (calRatio > 1.05) {
      baseScore -= 15;
      findings.add(
        DiagnosticFinding(
          id: 'cal_high',
          title: 'Calories Above Goal',
          description: 'You have consumed ${calories.round()} kcal (${(calRatio * 100).round()}% of target). Exceeding target may impact your weight loss goal.',
          severity: DiagnosticSeverity.warning,
          icon: Icons.trending_up_rounded,
          recommendation: 'Choose lighter options for your next meal or add a 20-minute evening walk.',
        ),
      );
    } else {
      findings.add(
        DiagnosticFinding(
          id: 'cal_optimal',
          title: 'Optimal Calorie Balance',
          description: 'Calorie intake is well-paced at ${calories.round()} / ${targetCalories.round()} kcal.',
          severity: DiagnosticSeverity.success,
          icon: Icons.check_circle_outline_rounded,
          recommendation: 'Keep maintaining this steady caloric rhythm.',
        ),
      );
    }

    // RULE 3: Low Protein Check
    final targetProtein = userContext.goal.toLowerCase().contains('muscle') ? 140.0 : 120.0;
    if (protein < targetProtein * 0.70) {
      baseScore -= 15;
      findings.add(
        DiagnosticFinding(
          id: 'protein_low',
          title: 'Low Protein Intake',
          description: 'Logged ${protein.round()}g protein out of ${targetProtein.round()}g target. Protein is vital for muscle recovery and satiety.',
          severity: DiagnosticSeverity.alert,
          icon: Icons.fitness_center_rounded,
          recommendation: 'Add Greek yogurt, chicken breast, salmon, or eggs to your next meal.',
        ),
      );
    } else {
      findings.add(
        DiagnosticFinding(
          id: 'protein_good',
          title: 'Great Protein Intake',
          description: 'You are on track with ${protein.round()}g of quality protein consumed today.',
          severity: DiagnosticSeverity.success,
          icon: Icons.verified_rounded,
          recommendation: 'Excellent muscle recovery support.',
        ),
      );
    }

    // RULE 4: Excess Sugar Check
    if (sugar > 35.0) {
      baseScore -= 10;
      findings.add(
        DiagnosticFinding(
          id: 'sugar_excess',
          title: 'Excess Sugar Intake',
          description: 'Logged ${sugar.round()}g sugar today. High sugar intake can cause energy crashes and spike insulin.',
          severity: DiagnosticSeverity.alert,
          icon: Icons.warning_amber_rounded,
          recommendation: 'Swap sugary drinks and desserts for whole fruits, dark chocolate, or sparkling water.',
        ),
      );
    }

    // RULE 5: Low Fiber Check
    if (fiber < 20.0) {
      baseScore -= 10;
      findings.add(
        DiagnosticFinding(
          id: 'fiber_low',
          title: 'Low Dietary Fiber',
          description: 'Logged ${fiber.round()}g fiber (recommended 25-30g). Adequate fiber supports digestion and heart health.',
          severity: DiagnosticSeverity.warning,
          icon: Icons.grass_rounded,
          recommendation: 'Include chia seeds, oats, berries, or leafy greens in your menu.',
        ),
      );
    } else {
      findings.add(
        DiagnosticFinding(
          id: 'fiber_good',
          title: 'Healthy Fiber Level',
          description: 'Logged ${fiber.round()}g of dietary fiber today.',
          severity: DiagnosticSeverity.success,
          icon: Icons.eco_rounded,
          recommendation: 'Gut health is well supported.',
        ),
      );
    }

    // RULE 6 & 7: Hydration Check (Good vs Poor)
    final waterRatio = waterMl / (targetWaterMl > 0 ? targetWaterMl : 2500);
    if (waterRatio >= 0.85) {
      findings.add(
        DiagnosticFinding(
          id: 'water_good',
          title: 'Good Hydration',
          description: 'Hydration is optimal at $waterMl ml / $targetWaterMl ml (${(waterRatio * 100).round()}% goal reached).',
          severity: DiagnosticSeverity.success,
          icon: Icons.local_drink_rounded,
          recommendation: 'Keep sipping water throughout the evening.',
        ),
      );
    } else if (waterRatio < 0.60) {
      baseScore -= 15;
      findings.add(
        DiagnosticFinding(
          id: 'water_poor',
          title: 'Poor Hydration',
          description: 'You have only logged $waterMl ml of water (${(waterRatio * 100).round()}% of $targetWaterMl ml target). Dehydration causes fatigue and cravings.',
          severity: DiagnosticSeverity.alert,
          icon: Icons.water_drop_outlined,
          recommendation: 'Drink a 500ml glass of water immediately.',
        ),
      );
    }

    final finalScore = baseScore.clamp(40, 100);

    String narrativeTitle = 'Optimal Nutritional Balance!';
    String narrative = 'Your overall nutrition today is well balanced. Keep maintaining your steady macro distribution and hydration level.';

    if (finalScore < 70) {
      narrativeTitle = 'Nutritional Adjustments Recommended';
      narrative = 'Your protein and hydration levels need attention today. Adding a high-protein snack and drinking 500ml of water before dinner will bring your macros right back on target!';
    } else if (finalScore < 85) {
      narrativeTitle = 'Good Progress - Minor Tweaks Needed';
      narrative = 'You are doing great! Focus on boosting your fiber intake with fresh veggies or chia seeds to reach top nutritional health.';
    }

    return NutritionHealthReport(
      healthScore: finalScore,
      summaryTitle: narrativeTitle,
      summaryNarrative: narrative,
      findings: findings,
      totalCalories: calories,
      totalProtein: protein,
      totalCarbs: carbs,
      totalFat: fat,
      totalFiber: fiber,
      totalSugar: sugar,
      totalWater: waterMl,
    );
  }
}
