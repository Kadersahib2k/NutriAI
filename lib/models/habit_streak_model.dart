import 'package:flutter/material.dart';

enum StreakCategory {
  mealStreak,
  waterStreak,
  workoutStreak,
  loginStreak,
  overallHealthyDays,
}

class StreakItem {
  final StreakCategory category;
  final String title;
  final IconData icon;
  final Color color;
  final int currentStreak;
  final int longestStreak;
  final String? lastActivityDate; // e.g. "2026-07-29"
  final bool isCompletedToday;

  StreakItem({
    required this.category,
    required this.title,
    required this.icon,
    required this.color,
    required this.currentStreak,
    required this.longestStreak,
    this.lastActivityDate,
    required this.isCompletedToday,
  });

  StreakItem copyWith({
    int? currentStreak,
    int? longestStreak,
    String? lastActivityDate,
    bool? isCompletedToday,
  }) {
    return StreakItem(
      category: category,
      title: title,
      icon: icon,
      color: color,
      currentStreak: currentStreak ?? this.currentStreak,
      longestStreak: longestStreak ?? this.longestStreak,
      lastActivityDate: lastActivityDate ?? this.lastActivityDate,
      isCompletedToday: isCompletedToday ?? this.isCompletedToday,
    );
  }

  factory StreakItem.fromJson(Map<String, dynamic> json) {
    final category = StreakCategory.values.firstWhere(
      (e) => e.name == json['category'],
      orElse: () => StreakCategory.mealStreak,
    );

    IconData icon;
    Color color;
    switch (category) {
      case StreakCategory.mealStreak:
        icon = Icons.restaurant_rounded;
        color = const Color(0xFF10B981);
        break;
      case StreakCategory.waterStreak:
        icon = Icons.water_drop_rounded;
        color = const Color(0xFF3B82F6);
        break;
      case StreakCategory.workoutStreak:
        icon = Icons.fitness_center_rounded;
        color = const Color(0xFFF97316);
        break;
      case StreakCategory.loginStreak:
        icon = Icons.phone_android_rounded;
        color = const Color(0xFFEC4899);
        break;
      case StreakCategory.overallHealthyDays:
        icon = Icons.local_fire_department_rounded;
        color = const Color(0xFF8B5CF6);
        break;
    }

    return StreakItem(
      category: category,
      title: json['title'] as String,
      icon: icon,
      color: color,
      currentStreak: json['currentStreak'] as int? ?? 0,
      longestStreak: json['longestStreak'] as int? ?? 0,
      lastActivityDate: json['lastActivityDate'] as String?,
      isCompletedToday: json['isCompletedToday'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'category': category.name,
      'title': title,
      'currentStreak': currentStreak,
      'longestStreak': longestStreak,
      'lastActivityDate': lastActivityDate,
      'isCompletedToday': isCompletedToday,
    };
  }

  static List<StreakItem> getDefaultStreaks() {
    final today = DateTime.now().toIso8601String().split('T').first;
    return [
      StreakItem(
        category: StreakCategory.mealStreak,
        title: 'Meal Streak',
        icon: Icons.restaurant_rounded,
        color: const Color(0xFF10B981),
        currentStreak: 5,
        longestStreak: 12,
        lastActivityDate: today,
        isCompletedToday: true,
      ),
      StreakItem(
        category: StreakCategory.waterStreak,
        title: 'Water Streak',
        icon: Icons.water_drop_rounded,
        color: const Color(0xFF3B82F6),
        currentStreak: 4,
        longestStreak: 10,
        lastActivityDate: today,
        isCompletedToday: true,
      ),
      StreakItem(
        category: StreakCategory.workoutStreak,
        title: 'Workout Streak',
        icon: Icons.fitness_center_rounded,
        color: const Color(0xFFF97316),
        currentStreak: 3,
        longestStreak: 7,
        lastActivityDate: today,
        isCompletedToday: true,
      ),
      StreakItem(
        category: StreakCategory.loginStreak,
        title: 'Login Streak',
        icon: Icons.phone_android_rounded,
        color: const Color(0xFFEC4899),
        currentStreak: 8,
        longestStreak: 21,
        lastActivityDate: today,
        isCompletedToday: true,
      ),
      StreakItem(
        category: StreakCategory.overallHealthyDays,
        title: 'Overall Healthy Days',
        icon: Icons.local_fire_department_rounded,
        color: const Color(0xFF8B5CF6),
        currentStreak: 6,
        longestStreak: 15,
        lastActivityDate: today,
        isCompletedToday: true,
      ),
    ];
  }
}
