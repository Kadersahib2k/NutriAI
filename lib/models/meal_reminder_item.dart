enum MealType { breakfast, lunch, dinner, snack }

class MealReminderItem {
  final MealType mealType;
  final String title;
  final String message;
  final String time; // e.g. "08:00 AM"
  final bool enabled;
  final List<String> repeatDays; // e.g. ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]

  MealReminderItem({
    required this.mealType,
    required this.title,
    required this.message,
    required this.time,
    required this.enabled,
    required this.repeatDays,
  });

  String get mealName {
    switch (mealType) {
      case MealType.breakfast:
        return 'Breakfast';
      case MealType.lunch:
        return 'Lunch';
      case MealType.dinner:
        return 'Dinner';
      case MealType.snack:
        return 'Snacks';
    }
  }

  String get repeatDaysSummary {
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
    if (repeatDays.isEmpty) return 'Disabled (No Days)';
    return repeatDays.join(', ');
  }

  MealReminderItem copyWith({
    MealType? mealType,
    String? title,
    String? message,
    String? time,
    bool? enabled,
    List<String>? repeatDays,
  }) {
    return MealReminderItem(
      mealType: mealType ?? this.mealType,
      title: title ?? this.title,
      message: message ?? this.message,
      time: time ?? this.time,
      enabled: enabled ?? this.enabled,
      repeatDays: repeatDays ?? this.repeatDays,
    );
  }

  factory MealReminderItem.fromJson(Map<String, dynamic> json) {
    return MealReminderItem(
      mealType: MealType.values.firstWhere(
        (e) => e.name == json['mealType'],
        orElse: () => MealType.breakfast,
      ),
      title: json['title'] as String,
      message: json['message'] as String,
      time: json['time'] as String,
      enabled: json['enabled'] as bool? ?? true,
      repeatDays: (json['repeatDays'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'mealType': mealType.name,
      'title': title,
      'message': message,
      'time': time,
      'enabled': enabled,
      'repeatDays': repeatDays,
    };
  }

  static List<MealReminderItem> getDefaultMealReminders() {
    return [
      MealReminderItem(
        mealType: MealType.breakfast,
        title: '🍳 Time for Breakfast!',
        message: 'Fuel your body with a healthy meal to kickstart your morning.',
        time: '08:00 AM',
        enabled: true,
        repeatDays: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
      ),
      MealReminderItem(
        mealType: MealType.lunch,
        title: '🥗 Time for Lunch!',
        message: 'Keep your energy high with a balanced, nutrient-rich lunch.',
        time: '01:00 PM',
        enabled: true,
        repeatDays: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
      ),
      MealReminderItem(
        mealType: MealType.snack,
        title: '🍎 Healthy Snack Time!',
        message: 'Grab a light & nutritious bite to stay active and energized.',
        time: '04:30 PM',
        enabled: true,
        repeatDays: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
      ),
      MealReminderItem(
        mealType: MealType.dinner,
        title: '🍲 Time for Dinner!',
        message: 'Wrap up your day with a satisfying and nutritious dinner.',
        time: '07:30 PM',
        enabled: true,
        repeatDays: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
      ),
    ];
  }
}
