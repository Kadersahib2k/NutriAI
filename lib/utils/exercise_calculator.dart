import 'package:flutter/material.dart';
import '../models/exercise_log.dart';
import '../models/exercise_activity.dart';

class ExerciseCalculator {
  ExerciseCalculator._();

  /// Default weight in kg to use when user weight is unpopulated
  static const double defaultUserWeightKg = 70.0;

  /// Calculate calories burned based on scientific MET formula:
  /// Calories = MET * Weight (kg) * (Duration in minutes / 60)
  static double calculateCaloriesBurned({
    required double met,
    required double weightKg,
    required int durationMinutes,
  }) {
    if (durationMinutes <= 0 || met <= 0) return 0.0;
    final effectiveWeight = weightKg > 0 ? weightKg : defaultUserWeightKg;
    final calories = met * effectiveWeight * (durationMinutes / 60.0);
    return double.parse(calories.toStringAsFixed(1));
  }

  /// Reusable method to calculate calories burned using:
  /// - User Weight (kg)
  /// - Exercise Type (ExerciseActivity)
  /// - Duration (minutes)
  /// - Intensity ('Light', 'Moderate', 'Vigorous')
  static double calculateCaloriesForActivity({
    required ExerciseActivity activity,
    required String intensity,
    required int durationMinutes,
    required double weightKg,
  }) {
    final met = activity.getMetForIntensity(intensity);
    return calculateCaloriesBurned(
      met: met,
      weightKg: weightKg,
      durationMinutes: durationMinutes,
    );
  }

  /// Reusable method to calculate burn rate (kcal / minute) for an exercise type & intensity
  static double calculateBurnRatePerMinute({
    required ExerciseActivity activity,
    required String intensity,
    required double weightKg,
  }) {
    final met = activity.getMetForIntensity(intensity);
    final effectiveWeight = weightKg > 0 ? weightKg : defaultUserWeightKg;
    final rate = (met * effectiveWeight) / 60.0;
    return double.parse(rate.toStringAsFixed(2));
  }

  /// Format duration into hours and minutes display string (e.g. 1h 15m or 45m)
  static String formatDuration(int minutes) {
    if (minutes <= 0) return '0 mins';
    if (minutes < 60) return '$minutes mins';
    final hours = minutes ~/ 60;
    final mins = minutes % 60;
    if (mins == 0) return '${hours}h';
    return '${hours}h ${mins}m';
  }

  /// Summarize a list of exercise logs
  static Map<String, dynamic> aggregateWorkoutStats(List<ExerciseLog> logs) {
    int totalMinutes = 0;
    double totalCalories = 0.0;
    final Map<String, double> categoryCalories = {};
    final Map<String, int> categoryMinutes = {};

    for (final log in logs) {
      totalMinutes += log.durationMinutes;
      totalCalories += log.caloriesBurned;

      final cat = log.category;
      categoryCalories[cat] = (categoryCalories[cat] ?? 0.0) + log.caloriesBurned;
      categoryMinutes[cat] = (categoryMinutes[cat] ?? 0) + log.durationMinutes;
    }

    final double avgBurnRate = totalMinutes > 0 ? (totalCalories / totalMinutes) : 0.0;

    return {
      'totalMinutes': totalMinutes,
      'totalCalories': totalCalories,
      'workoutCount': logs.length,
      'avgBurnRate': double.parse(avgBurnRate.toStringAsFixed(1)),
      'categoryCalories': categoryCalories,
      'categoryMinutes': categoryMinutes,
    };
  }

  /// Generate AI Fitness Recommendations based on today's workouts, history, calorie deficit/surplus & goal
  static List<Map<String, dynamic>> generateWorkoutInsights({
    required List<ExerciseLog> todayLogs,
    required List<ExerciseLog> recentLogs,
    required double consumedCalories,
    required double targetCalories,
    required double burnedCalories,
    required String userGoal,
  }) {
    final List<Map<String, dynamic>> insights = [];
    final netCalories = consumedCalories - burnedCalories;
    final stats = aggregateWorkoutStats(todayLogs);
    final int activeMins = stats['totalMinutes'] as int;

    // 1. High Burn / Accomplishment Insight
    if (burnedCalories >= 400) {
      insights.add({
        'title': '🔥 High Energy Output!',
        'message': 'You have burned ${burnedCalories.round()} kcal today across $activeMins active minutes. Hydrate well to support muscle recovery!',
        'category': 'Achievement',
        'color': Colors.deepOrange,
        'icon': Icons.local_fire_department,
        'suggestion': 'Consider adding 20-25g of post-workout protein.',
      });
    }

    // 2. Inactivity Insight
    if (todayLogs.isEmpty) {
      if (userGoal == 'Lose Weight') {
        insights.add({
          'title': '⚡ Boost Your Deficit',
          'message': 'No exercise logged today yet. A 25-minute brisk walk burns ~120 kcal and keeps your metabolic rate elevated.',
          'category': 'Motivation',
          'color': Colors.amber.shade800,
          'icon': Icons.directions_walk,
          'suggestion': 'Try a short 20-min cardio or walk session.',
        });
      } else {
        insights.add({
          'title': '💪 Stay Active Today',
          'message': 'Logging even 15–20 minutes of light exercise or stretching maintains your daily streak and boosts energy.',
          'category': 'Motivation',
          'color': Colors.blue,
          'icon': Icons.fitness_center,
          'suggestion': 'Log a light workout or stretching routine.',
        });
      }
    }

    // 3. Goal & Calorie Surplus/Deficit Balance
    if (userGoal == 'Lose Weight' && netCalories > targetCalories) {
      final excess = (netCalories - targetCalories).round();
      insights.add({
        'title': '⚖️ Calorie Balance Warning',
        'message': 'Your net intake exceeds your daily budget by ~$excess kcal. A 30-min HIIT or jogging session can balance your goal.',
        'category': 'Balance',
        'color': Colors.redAccent,
        'icon': Icons.warning_amber_rounded,
        'suggestion': '30 mins of Moderate Jogging (~250 kcal).',
      });
    } else if (userGoal == 'Gain Muscle' && burnedCalories > 500) {
      insights.add({
        'title': '🥩 Refuel Muscle Glycogen',
        'message': 'You had a heavy workout session burning ${burnedCalories.round()} kcal. Ensure your meal intake covers protein & carbs.',
        'category': 'Nutrition',
        'color': Colors.green,
        'icon': Icons.restaurant,
        'suggestion': 'Eat a balanced meal within 2 hours post-workout.',
      });
    }

    // 4. Variety & Balance
    if (todayLogs.isNotEmpty) {
      final hasStrength = todayLogs.any((l) => l.category == 'Strength');
      final hasCardio = todayLogs.any((l) => l.category == 'Cardio');

      if (hasCardio && !hasStrength && recentLogs.length > 3) {
        insights.add({
          'title': '🏋️ Balance With Strength Training',
          'message': 'Cardio is great for heart health! Pairing it with resistance training builds lean muscle mass.',
          'category': 'Recommendation',
          'color': Colors.purple,
          'icon': Icons.fitness_center,
          'suggestion': 'Plan a 20-min resistance session tomorrow.',
        });
      } else if (hasStrength && !hasCardio) {
        insights.add({
          'title': '🏃 Active Recovery & Cardio',
          'message': 'Great strength session! Adding 10-15 mins of light cardio helps flush lactic acid and improves stamina.',
          'category': 'Recommendation',
          'color': Colors.teal,
          'icon': Icons.directions_run,
          'suggestion': 'Cool down with a 10-min light walking or cycling session.',
        });
      }
    }

    // Default Fallback Recommendation if list is empty
    if (insights.isEmpty) {
      insights.add({
        'title': '🎯 AI Fitness Recommendation',
        'message': 'Aim for 30 active minutes of moderate movement daily to improve cardiovascular endurance and metabolic balance.',
        'category': 'General',
        'color': Colors.indigo,
        'icon': Icons.lightbulb_outline,
        'suggestion': 'Log your workouts to unlock personalized AI guidance.',
      });
    }

    return insights;
  }
}
