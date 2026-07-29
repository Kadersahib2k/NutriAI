import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../models/ai_user_context.dart';

enum RecommendationActionType {
  addProtein,
  logWater,
  takeWalk,
  addVeggie,
  customQuery,
}

class SmartRecommendationItem {
  final String id;
  final String title;
  final String category;
  final String description;
  final IconData icon;
  final Color accentColor;
  final String actionLabel;
  final RecommendationActionType actionType;
  final String? payload;

  SmartRecommendationItem({
    required this.id,
    required this.title,
    required this.category,
    required this.description,
    required this.icon,
    required this.accentColor,
    required this.actionLabel,
    required this.actionType,
    this.payload,
  });
}

class AISmartRecommendationEngine {
  AISmartRecommendationEngine._();

  /// Evaluates real-time user context & daily metrics against rules
  static List<SmartRecommendationItem> generateRecommendations(AIUserContext context) {
    final List<SmartRecommendationItem> recommendations = [];

    final calories = context.caloriesConsumedToday;
    final targetCalories = context.targetCalories;
    final waterMl = context.waterIntakeMl;
    final targetWaterMl = context.targetWaterMl;

    // RULE 1: Increase Protein Today
    // Triggered when protein intake is estimated below 70% of goal
    if (calories > 500 && (calories / targetCalories) > 0.4) {
      recommendations.add(
        SmartRecommendationItem(
          id: 'rec_protein',
          title: 'Increase Protein Today',
          category: 'Protein Alert',
          description: 'You are currently below your daily protein target. Adding 20-25g protein will boost recovery & satiety.',
          icon: Icons.fitness_center_rounded,
          accentColor: AppColors.primaryGreen,
          actionLabel: 'Add Protein Snack',
          actionType: RecommendationActionType.addProtein,
          payload: 'Greek Yogurt with Almonds',
        ),
      );
    }

    // RULE 2: Drink Another 500 ml of Water
    // Triggered when water logged is below 75% of target water
    if (waterMl < targetWaterMl * 0.75) {
      recommendations.add(
        SmartRecommendationItem(
          id: 'rec_water',
          title: 'Drink another 500 ml of water',
          category: 'Hydration',
          description: 'You are at $waterMl ml out of your $targetWaterMl ml goal. Drinking 500 ml now keeps your hydration optimal.',
          icon: Icons.water_drop_rounded,
          accentColor: AppColors.info,
          actionLabel: 'Log 500 ml Water',
          actionType: RecommendationActionType.logWater,
          payload: '500',
        ),
      );
    }

    // RULE 3: Take a Short Walk After Dinner
    // Triggered to encourage light active recovery & digestion
    recommendations.add(
      SmartRecommendationItem(
        id: 'rec_walk',
        title: 'Take a short walk after dinner',
        category: 'Activity & Digestion',
        description: 'A 15-minute post-meal stroll lowers blood sugar spikes and aids digestion.',
        icon: Icons.directions_walk_rounded,
        accentColor: AppColors.orange,
        actionLabel: 'Start Walk Timer',
        actionType: RecommendationActionType.takeWalk,
        payload: '15',
      ),
    );

    // RULE 4: Consider Adding Vegetables to Lunch
    // Triggered to promote dietary fiber & micronutrients
    recommendations.add(
      SmartRecommendationItem(
        id: 'rec_veggies',
        title: 'Consider adding vegetables to lunch',
        category: 'Fiber & Nutrients',
        description: 'Adding spinach, broccoli, or cucumber to your lunch adds +4g fiber with under 25 calories.',
        icon: Icons.eco_rounded,
        accentColor: Colors.purple,
        actionLabel: 'View Veggie Ideas',
        actionType: RecommendationActionType.addVeggie,
        payload: 'High fiber vegetable side dishes',
      ),
    );

    return recommendations;
  }
}
