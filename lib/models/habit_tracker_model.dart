import 'package:flutter/material.dart';

enum HabitType {
  mealsLogged,
  waterGoalCompleted,
  workoutCompleted,
  weightLogged,
  appOpened,
  aiCoachUsed,
}

class HabitTrackerItem {
  final HabitType type;
  final String title;
  final IconData icon;
  final Color color;
  final bool isCompletedToday;
  final int weeklyCount; // Days completed this week (0..7)
  final int monthlyCount; // Days completed this month (0..31)

  HabitTrackerItem({
    required this.type,
    required this.title,
    required this.icon,
    required this.color,
    required this.isCompletedToday,
    required this.weeklyCount,
    required this.monthlyCount,
  });

  double get dailyPercent => isCompletedToday ? 1.0 : 0.0;
  double get weeklyPercent => (weeklyCount / 7.0).clamp(0.0, 1.0);
  double get monthlyPercent => (monthlyCount / 30.0).clamp(0.0, 1.0);

  HabitTrackerItem copyWith({
    bool? isCompletedToday,
    int? weeklyCount,
    int? monthlyCount,
  }) {
    return HabitTrackerItem(
      type: type,
      title: title,
      icon: icon,
      color: color,
      isCompletedToday: isCompletedToday ?? this.isCompletedToday,
      weeklyCount: weeklyCount ?? this.weeklyCount,
      monthlyCount: monthlyCount ?? this.monthlyCount,
    );
  }

  factory HabitTrackerItem.fromJson(Map<String, dynamic> json) {
    final type = HabitType.values.firstWhere(
      (e) => e.name == json['type'],
      orElse: () => HabitType.mealsLogged,
    );

    IconData icon;
    Color color;
    switch (type) {
      case HabitType.mealsLogged:
        icon = Icons.restaurant_rounded;
        color = const Color(0xFF10B981);
        break;
      case HabitType.waterGoalCompleted:
        icon = Icons.water_drop_rounded;
        color = const Color(0xFF3B82F6);
        break;
      case HabitType.workoutCompleted:
        icon = Icons.fitness_center_rounded;
        color = const Color(0xFFF97316);
        break;
      case HabitType.weightLogged:
        icon = Icons.monitor_weight_rounded;
        color = const Color(0xFF8B5CF6);
        break;
      case HabitType.appOpened:
        icon = Icons.phone_android_rounded;
        color = const Color(0xFFEC4899);
        break;
      case HabitType.aiCoachUsed:
        icon = Icons.auto_awesome_rounded;
        color = const Color(0xFF06B6D4);
        break;
    }

    return HabitTrackerItem(
      type: type,
      title: json['title'] as String,
      icon: icon,
      color: color,
      isCompletedToday: json['isCompletedToday'] as bool? ?? false,
      weeklyCount: json['weeklyCount'] as int? ?? 0,
      monthlyCount: json['monthlyCount'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'type': type.name,
      'title': title,
      'isCompletedToday': isCompletedToday,
      'weeklyCount': weeklyCount,
      'monthlyCount': monthlyCount,
    };
  }

  static List<HabitTrackerItem> getDefaultHabits() {
    return [
      HabitTrackerItem(
        type: HabitType.mealsLogged,
        title: 'Meals Logged',
        icon: Icons.restaurant_rounded,
        color: const Color(0xFF10B981),
        isCompletedToday: true,
        weeklyCount: 6,
        monthlyCount: 24,
      ),
      HabitTrackerItem(
        type: HabitType.waterGoalCompleted,
        title: 'Water Goal Completed',
        icon: Icons.water_drop_rounded,
        color: const Color(0xFF3B82F6),
        isCompletedToday: true,
        weeklyCount: 5,
        monthlyCount: 21,
      ),
      HabitTrackerItem(
        type: HabitType.workoutCompleted,
        title: 'Workout Completed',
        icon: Icons.fitness_center_rounded,
        color: const Color(0xFFF97316),
        isCompletedToday: false,
        weeklyCount: 4,
        monthlyCount: 16,
      ),
      HabitTrackerItem(
        type: HabitType.weightLogged,
        title: 'Weight Logged',
        icon: Icons.monitor_weight_rounded,
        color: const Color(0xFF8B5CF6),
        isCompletedToday: true,
        weeklyCount: 2,
        monthlyCount: 8,
      ),
      HabitTrackerItem(
        type: HabitType.appOpened,
        title: 'App Opened',
        icon: Icons.phone_android_rounded,
        color: const Color(0xFFEC4899),
        isCompletedToday: true,
        weeklyCount: 7,
        monthlyCount: 28,
      ),
      HabitTrackerItem(
        type: HabitType.aiCoachUsed,
        title: 'AI Coach Used',
        icon: Icons.auto_awesome_rounded,
        color: const Color(0xFF06B6D4),
        isCompletedToday: true,
        weeklyCount: 5,
        monthlyCount: 19,
      ),
    ];
  }
}
