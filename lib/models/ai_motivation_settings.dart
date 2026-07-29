class AIMotivationSettings {
  final bool enabled;
  final String deliveryTime; // e.g. "09:00 AM"
  final bool enableStreakAlerts;
  final bool enableHydrationAlerts;
  final bool enableWorkoutGoalNudges;
  final bool enableCalorieNudges;

  AIMotivationSettings({
    required this.enabled,
    required this.deliveryTime,
    required this.enableStreakAlerts,
    required this.enableHydrationAlerts,
    required this.enableWorkoutGoalNudges,
    required this.enableCalorieNudges,
  });

  AIMotivationSettings copyWith({
    bool? enabled,
    String? deliveryTime,
    bool? enableStreakAlerts,
    bool? enableHydrationAlerts,
    bool? enableWorkoutGoalNudges,
    bool? enableCalorieNudges,
  }) {
    return AIMotivationSettings(
      enabled: enabled ?? this.enabled,
      deliveryTime: deliveryTime ?? this.deliveryTime,
      enableStreakAlerts: enableStreakAlerts ?? this.enableStreakAlerts,
      enableHydrationAlerts: enableHydrationAlerts ?? this.enableHydrationAlerts,
      enableWorkoutGoalNudges: enableWorkoutGoalNudges ?? this.enableWorkoutGoalNudges,
      enableCalorieNudges: enableCalorieNudges ?? this.enableCalorieNudges,
    );
  }

  factory AIMotivationSettings.defaultSettings() {
    return AIMotivationSettings(
      enabled: true,
      deliveryTime: '09:00 AM',
      enableStreakAlerts: true,
      enableHydrationAlerts: true,
      enableWorkoutGoalNudges: true,
      enableCalorieNudges: true,
    );
  }

  factory AIMotivationSettings.fromJson(Map<String, dynamic> json) {
    return AIMotivationSettings(
      enabled: json['enabled'] as bool? ?? true,
      deliveryTime: json['deliveryTime'] as String? ?? '09:00 AM',
      enableStreakAlerts: json['enableStreakAlerts'] as bool? ?? true,
      enableHydrationAlerts: json['enableHydrationAlerts'] as bool? ?? true,
      enableWorkoutGoalNudges: json['enableWorkoutGoalNudges'] as bool? ?? true,
      enableCalorieNudges: json['enableCalorieNudges'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'enabled': enabled,
      'deliveryTime': deliveryTime,
      'enableStreakAlerts': enableStreakAlerts,
      'enableHydrationAlerts': enableHydrationAlerts,
      'enableWorkoutGoalNudges': enableWorkoutGoalNudges,
      'enableCalorieNudges': enableCalorieNudges,
    };
  }
}
