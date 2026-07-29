import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../models/food_log.dart';

class RatingBadge {
  final String label;
  final double score; // 0.0 to 5.0
  final Color color;
  final String detail;

  RatingBadge({
    required this.label,
    required this.score,
    required this.color,
    required this.detail,
  });
}

class AIMealRatingResult {
  final String mealName;
  final double calories;
  final int nutritionScore; // 0 to 100
  final RatingBadge proteinRating;
  final RatingBadge fiberRating;
  final RatingBadge sugarRating;
  final String overallRecommendation;

  AIMealRatingResult({
    required this.mealName,
    required this.calories,
    required this.nutritionScore,
    required this.proteinRating,
    required this.fiberRating,
    required this.sugarRating,
    required this.overallRecommendation,
  });
}

class AIMealRatingEngine {
  AIMealRatingEngine._();

  /// Evaluates any logged meal item and returns a structured AI rating
  static AIMealRatingResult rateMeal(FoodLog log) {
    final protein = log.protein;
    final fiber = log.fiber;
    final calories = log.calories > 0 ? log.calories : 250.0;
    
    // Estimate sugar from food item carbs if sugar field is 0
    final sugar = log.carbs > 20 ? (log.carbs * 0.4) : 2.0;

    int score = 70; // Base score

    // 1. PROTEIN RATING
    RatingBadge proteinBadge;
    final proteinDensity = (protein / calories) * 100; // g protein per 100 kcal
    if (protein >= 30 || proteinDensity >= 8.0) {
      score += 15;
      proteinBadge = RatingBadge(
        label: 'Excellent',
        score: 5.0,
        color: AppColors.primaryGreen,
        detail: '${protein.round()}g protein',
      );
    } else if (protein >= 15 || proteinDensity >= 4.0) {
      score += 8;
      proteinBadge = RatingBadge(
        label: 'Good',
        score: 4.0,
        color: AppColors.primaryGreen,
        detail: '${protein.round()}g protein',
      );
    } else if (protein >= 8) {
      proteinBadge = RatingBadge(
        label: 'Moderate',
        score: 3.0,
        color: AppColors.warning,
        detail: '${protein.round()}g protein',
      );
    } else {
      score -= 10;
      proteinBadge = RatingBadge(
        label: 'Low',
        score: 2.0,
        color: AppColors.red,
        detail: '${protein.round()}g protein',
      );
    }

    // 2. FIBER RATING
    RatingBadge fiberBadge;
    if (fiber >= 6.0) {
      score += 10;
      fiberBadge = RatingBadge(
        label: 'High Fiber',
        score: 5.0,
        color: AppColors.primaryGreen,
        detail: '${fiber.toStringAsFixed(1)}g fiber',
      );
    } else if (fiber >= 3.0) {
      score += 5;
      fiberBadge = RatingBadge(
        label: 'Good',
        score: 4.0,
        color: AppColors.primaryGreen,
        detail: '${fiber.toStringAsFixed(1)}g fiber',
      );
    } else {
      fiberBadge = RatingBadge(
        label: 'Low Fiber',
        score: 2.5,
        color: AppColors.warning,
        detail: '${fiber.toStringAsFixed(1)}g fiber',
      );
    }

    // 3. SUGAR RATING
    RatingBadge sugarBadge;
    if (sugar <= 5.0) {
      score += 5;
      sugarBadge = RatingBadge(
        label: 'Low Sugar ✅',
        score: 5.0,
        color: AppColors.primaryGreen,
        detail: '${sugar.round()}g sugar',
      );
    } else if (sugar <= 15.0) {
      sugarBadge = RatingBadge(
        label: 'Moderate',
        score: 3.5,
        color: AppColors.warning,
        detail: '${sugar.round()}g sugar',
      );
    } else {
      score -= 15;
      sugarBadge = RatingBadge(
        label: 'High Sugar ⚠️',
        score: 1.5,
        color: AppColors.red,
        detail: '${sugar.round()}g sugar',
      );
    }

    final finalScore = score.clamp(35, 98);

    // 4. OVERALL RECOMMENDATION
    String recommendation = '';
    if (finalScore >= 85) {
      recommendation = 'Fantastic meal choice! High in protein and well balanced for satiety and energy levels.';
    } else if (finalScore >= 70) {
      recommendation = 'Good meal! To make it exceptional, consider adding a side of green vegetables or a glass of water.';
    } else {
      recommendation = 'This meal is higher in refined carbs/sugar. Balance your next meal with lean protein and leafy greens!';
    }

    return AIMealRatingResult(
      mealName: log.name,
      calories: calories,
      nutritionScore: finalScore,
      proteinRating: proteinBadge,
      fiberRating: fiberBadge,
      sugarRating: sugarBadge,
      overallRecommendation: recommendation,
    );
  }
}
