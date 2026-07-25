class HealthCalculator {
  HealthCalculator._();

  static int calculateTargetCalories({
    required double weight,
    required double height,
    required int age,
    required String gender,
    required String goal,
    required String activityLevel,
  }) {
    // 1. Calculate BMR (Mifflin-St Jeor)
    double bmr;
    if (gender == 'Male') {
      bmr = (10 * weight) + (6.25 * height) - (5 * age) + 5;
    } else if (gender == 'Female') {
      bmr = (10 * weight) + (6.25 * height) - (5 * age) - 161;
    } else {
      // Other/Default: Average of Male and Female BMR
      bmr = (10 * weight) + (6.25 * height) - (5 * age) - 78;
    }

    // 2. Calculate TDEE based on activity level multiplier
    double multiplier;
    switch (activityLevel) {
      case 'Sedentary':
        multiplier = 1.2;
        break;
      case 'Lightly Active':
        multiplier = 1.375;
        break;
      case 'Moderately Active':
        multiplier = 1.55;
        break;
      case 'Very Active':
        multiplier = 1.725;
        break;
      default:
        multiplier = 1.2;
    }
    double tdee = bmr * multiplier;

    // 3. Adjust based on Goal
    double target;
    switch (goal) {
      case 'Lose Weight':
        target = tdee - 500;
        // Apply safe minimum limits (1200 kcal for female, 1500 kcal for male)
        final minLimit = (gender == 'Female') ? 1200.0 : 1500.0;
        if (target < minLimit) target = minLimit;
        break;
      case 'Gain Muscle':
        target = tdee + 300;
        break;
      case 'Maintain Weight':
      default:
        target = tdee;
    }

    return target.round();
  }

  static int calculateTargetWater({
    required double weight,
    double workoutDurationMinutes = 0,
    String? weatherCondition,
    String activityLevel = 'Sedentary',
    int? customPreferenceOffset,
  }) {
    // 1. Base hydration rule: Weight * 35 ml
    double baseWater = weight * 35;

    // 2. Activity level adjustments
    double activityAdjustment = 0;
    switch (activityLevel) {
      case 'Lightly Active':
        activityAdjustment = 250;
        break;
      case 'Moderately Active':
        activityAdjustment = 500;
        break;
      case 'Very Active':
        activityAdjustment = 1000;
        break;
      case 'Sedentary':
      default:
        activityAdjustment = 0;
    }

    // 3. Workout duration offset: e.g. +350 ml for every 30 minutes of logged exercise
    double workoutAdjustment = (workoutDurationMinutes / 30) * 350;

    // 4. Weather adjustment: e.g. +500 ml for Hot weather, +250 ml for Humid conditions, -250 ml for Cold
    double weatherAdjustment = 0;
    if (weatherCondition != null) {
      final cond = weatherCondition.toLowerCase();
      if (cond == 'hot' || cond == 'sunny') {
        weatherAdjustment = 500;
      } else if (cond == 'humid') {
        weatherAdjustment = 250;
      } else if (cond == 'cold') {
        weatherAdjustment = -250;
      }
    }

    // 5. User preference offset
    double preferenceAdjustment = (customPreferenceOffset ?? 0).toDouble();

    // Sum all targets
    final double totalTarget = baseWater + activityAdjustment + workoutAdjustment + weatherAdjustment + preferenceAdjustment;

    // Constrain target within safe biological boundaries (1.5L to 8L)
    return totalTarget.round().clamp(1500, 8000);
  }

  // Task 9: Reusable hydration stats calculator method
  static Map<String, double> calculateHydrationStats({
    required List<Map<String, dynamic>> dailySummaries,
    required int todayIntakeMl,
  }) {
    final double today = todayIntakeMl.toDouble();

    // 1. Find yesterday's intake
    double yesterday = 0;
    final now = DateTime.now();
    final yesterdayStr = _formatDateKey(now.subtract(const Duration(days: 1)));

    for (final summary in dailySummaries) {
      if (summary['dateStr'] == yesterdayStr) {
        yesterday = (summary['waterConsumed'] as num? ?? summary['water'] as num? ?? 0.0).toDouble();
        break;
      }
    }

    final List<double> valuesAll = [];
    final List<double> values30 = [];
    final List<double> values7 = [];

    final date7Threshold = now.subtract(const Duration(days: 7));
    final date30Threshold = now.subtract(const Duration(days: 30));

    for (final summary in dailySummaries) {
      final dateStr = summary['dateStr'] as String? ?? '';
      final double consumed = (summary['waterConsumed'] as num? ?? summary['water'] as num? ?? 0.0).toDouble();

      try {
        final date = DateTime.parse(dateStr);
        if (date.isAfter(date30Threshold)) {
          values30.add(consumed);
        }
        if (date.isAfter(date7Threshold)) {
          values7.add(consumed);
        }
        valuesAll.add(consumed);
      } catch (_) {
        // Fallback for parsing errors
        values30.add(consumed);
        values7.add(consumed);
        valuesAll.add(consumed);
      }
    }

    // Include today's intake
    valuesAll.add(today);
    values30.add(today);
    values7.add(today);

    final double avg7 = values7.isEmpty ? 0 : values7.reduce((a, b) => a + b) / values7.length;
    final double avg30 = values30.isEmpty ? 0 : values30.reduce((a, b) => a + b) / values30.length;
    final double highest = valuesAll.isEmpty ? 0 : valuesAll.reduce((a, b) => a > b ? a : b);
    final double lowest = valuesAll.isEmpty ? 0 : valuesAll.reduce((a, b) => a < b ? a : b);

    return {
      'today': today,
      'yesterday': yesterday,
      'avg7': avg7,
      'avg30': avg30,
      'highest': highest,
      'lowest': lowest,
    };
  }

  static String _formatDateKey(DateTime date) {
    final year = date.year;
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }
}
