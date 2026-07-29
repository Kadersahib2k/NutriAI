enum WeightReminderFrequency { daily, weekly, monthly }

class WeightReminderModel {
  final bool enabled;
  final WeightReminderFrequency frequency;
  final String time; // e.g. "07:30 AM"
  final String weeklyDay; // e.g. "Sun" or "Mon"
  final int monthlyDay; // e.g. 1
  final String notificationTitle;
  final String notificationMessage;

  WeightReminderModel({
    required this.enabled,
    required this.frequency,
    required this.time,
    required this.weeklyDay,
    required this.monthlyDay,
    required this.notificationTitle,
    required this.notificationMessage,
  });

  String get frequencyText {
    switch (frequency) {
      case WeightReminderFrequency.daily:
        return 'Daily (Every Morning)';
      case WeightReminderFrequency.weekly:
        return 'Weekly (Every $weeklyDay)';
      case WeightReminderFrequency.monthly:
        return 'Monthly (Day $monthlyDay)';
    }
  }

  WeightReminderModel copyWith({
    bool? enabled,
    WeightReminderFrequency? frequency,
    String? time,
    String? weeklyDay,
    int? monthlyDay,
    String? notificationTitle,
    String? notificationMessage,
  }) {
    return WeightReminderModel(
      enabled: enabled ?? this.enabled,
      frequency: frequency ?? this.frequency,
      time: time ?? this.time,
      weeklyDay: weeklyDay ?? this.weeklyDay,
      monthlyDay: monthlyDay ?? this.monthlyDay,
      notificationTitle: notificationTitle ?? this.notificationTitle,
      notificationMessage: notificationMessage ?? this.notificationMessage,
    );
  }

  factory WeightReminderModel.defaultSettings() {
    return WeightReminderModel(
      enabled: true,
      frequency: WeightReminderFrequency.weekly,
      time: '07:30 AM',
      weeklyDay: 'Sun',
      monthlyDay: 1,
      notificationTitle: '⚖️ Time to record today\'s weight.',
      notificationMessage: 'Keep track of your body progress & stay consistent with your goal.',
    );
  }

  factory WeightReminderModel.fromJson(Map<String, dynamic> json) {
    return WeightReminderModel(
      enabled: json['enabled'] as bool? ?? true,
      frequency: WeightReminderFrequency.values.firstWhere(
        (e) => e.name == json['frequency'],
        orElse: () => WeightReminderFrequency.weekly,
      ),
      time: json['time'] as String? ?? '07:30 AM',
      weeklyDay: json['weeklyDay'] as String? ?? 'Sun',
      monthlyDay: json['monthlyDay'] as int? ?? 1,
      notificationTitle: json['notificationTitle'] as String? ?? '⚖️ Time to record today\'s weight.',
      notificationMessage: json['notificationMessage'] as String? ?? 'Keep track of your body progress.',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'enabled': enabled,
      'frequency': frequency.name,
      'time': time,
      'weeklyDay': weeklyDay,
      'monthlyDay': monthlyDay,
      'notificationTitle': notificationTitle,
      'notificationMessage': notificationMessage,
    };
  }
}
