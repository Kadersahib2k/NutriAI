enum ReminderCategory {
  meal,
  water,
  workout,
  weightCheck,
  sleep,
  aiTip,
}

class HabitReminder {
  final String id;
  final String title;
  final ReminderCategory category;
  final String time; // e.g. "08:00 AM" or "08:00 AM - 08:00 PM (Every 2h)"
  final bool enabled;
  final List<String> repeatDays; // e.g. ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
  final String description;

  HabitReminder({
    required this.id,
    required this.title,
    required this.category,
    required this.time,
    required this.enabled,
    required this.repeatDays,
    required this.description,
  });

  String get categoryName {
    switch (category) {
      case ReminderCategory.meal:
        return 'Meal';
      case ReminderCategory.water:
        return 'Water';
      case ReminderCategory.workout:
        return 'Workout';
      case ReminderCategory.weightCheck:
        return 'Weight Check';
      case ReminderCategory.sleep:
        return 'Sleep';
      case ReminderCategory.aiTip:
        return 'AI Tip';
    }
  }

  String get repeatScheduleText {
    if (repeatDays.length == 7) return 'Everyday';
    if (repeatDays.length == 5 &&
        repeatDays.contains('Mon') &&
        repeatDays.contains('Tue') &&
        repeatDays.contains('Wed') &&
        repeatDays.contains('Thu') &&
        repeatDays.contains('Fri')) {
      return 'Weekdays';
    }
    if (repeatDays.length == 2 &&
        repeatDays.contains('Sat') &&
        repeatDays.contains('Sun')) {
      return 'Weekends';
    }
    if (repeatDays.isEmpty) return 'Once';
    return repeatDays.join(', ');
  }

  HabitReminder copyWith({
    String? id,
    String? title,
    ReminderCategory? category,
    String? time,
    bool? enabled,
    List<String>? repeatDays,
    String? description,
  }) {
    return HabitReminder(
      id: id ?? this.id,
      title: title ?? this.title,
      category: category ?? this.category,
      time: time ?? this.time,
      enabled: enabled ?? this.enabled,
      repeatDays: repeatDays ?? this.repeatDays,
      description: description ?? this.description,
    );
  }

  factory HabitReminder.fromJson(Map<String, dynamic> json) {
    return HabitReminder(
      id: json['id'] as String,
      title: json['title'] as String,
      category: ReminderCategory.values.firstWhere(
        (e) => e.name == json['category'],
        orElse: () => ReminderCategory.meal,
      ),
      time: json['time'] as String,
      enabled: json['enabled'] as bool? ?? true,
      repeatDays: (json['repeatDays'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
      description: json['description'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'category': category.name,
      'time': time,
      'enabled': enabled,
      'repeatDays': repeatDays,
      'description': description,
    };
  }

  static List<HabitReminder> getDefaultReminders() {
    return [
      HabitReminder(
        id: 'meal_reminder',
        title: 'Meal Reminders',
        category: ReminderCategory.meal,
        time: '08:00 AM, 01:00 PM, 07:00 PM',
        enabled: true,
        repeatDays: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
        description: 'Scheduled alerts for Breakfast, Lunch & Dinner',
      ),
      HabitReminder(
        id: 'water_reminder',
        title: 'Water Reminders',
        category: ReminderCategory.water,
        time: '08:00 AM - 08:00 PM (Every 2 hrs)',
        enabled: true,
        repeatDays: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
        description: 'Smart hydration alerts throughout the day',
      ),
      HabitReminder(
        id: 'workout_reminder',
        title: 'Workout Reminders',
        category: ReminderCategory.workout,
        time: '05:30 PM',
        enabled: true,
        repeatDays: ['Mon', 'Wed', 'Fri'],
        description: 'Pre-workout alert & workout session prep',
      ),
      HabitReminder(
        id: 'weight_reminder',
        title: 'Weight Check Reminder',
        category: ReminderCategory.weightCheck,
        time: '07:30 AM',
        enabled: true,
        repeatDays: ['Sun'],
        description: 'Weekly body weight log & progress tracking',
      ),
      HabitReminder(
        id: 'sleep_reminder',
        title: 'Sleep Reminder',
        category: ReminderCategory.sleep,
        time: '10:30 PM',
        enabled: true,
        repeatDays: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
        description: 'Bedtime wind-down alert for 8 hours of rest',
      ),
      HabitReminder(
        id: 'ai_tip_reminder',
        title: 'AI Tip Reminder',
        category: ReminderCategory.aiTip,
        time: '09:00 AM',
        enabled: true,
        repeatDays: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
        description: 'Daily AI nutritional insight & coaching tip',
      ),
    ];
  }
}
