class WorkoutReminderModel {
  final bool enabled;
  final String time; // e.g. "05:30 PM"
  final List<String> repeatDays; // e.g. ["Mon", "Wed", "Fri"]
  final String notificationTitle;
  final String notificationMessage;
  final bool preWorkoutAlert; // 30 min before alert
  final bool postWorkoutAlert; // 30 min after alert

  WorkoutReminderModel({
    required this.enabled,
    required this.time,
    required this.repeatDays,
    required this.notificationTitle,
    required this.notificationMessage,
    required this.preWorkoutAlert,
    required this.postWorkoutAlert,
  });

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
    if (repeatDays.length == 3 &&
        repeatDays.contains('Mon') &&
        repeatDays.contains('Wed') &&
        repeatDays.contains('Fri')) {
      return 'Mon, Wed, Fri';
    }
    if (repeatDays.isEmpty) return 'No Days Selected';
    return repeatDays.join(', ');
  }

  WorkoutReminderModel copyWith({
    bool? enabled,
    String? time,
    List<String>? repeatDays,
    String? notificationTitle,
    String? notificationMessage,
    bool? preWorkoutAlert,
    bool? postWorkoutAlert,
  }) {
    return WorkoutReminderModel(
      enabled: enabled ?? this.enabled,
      time: time ?? this.time,
      repeatDays: repeatDays ?? this.repeatDays,
      notificationTitle: notificationTitle ?? this.notificationTitle,
      notificationMessage: notificationMessage ?? this.notificationMessage,
      preWorkoutAlert: preWorkoutAlert ?? this.preWorkoutAlert,
      postWorkoutAlert: postWorkoutAlert ?? this.postWorkoutAlert,
    );
  }

  factory WorkoutReminderModel.defaultSettings() {
    return WorkoutReminderModel(
      enabled: true,
      time: '05:30 PM',
      repeatDays: ['Mon', 'Wed', 'Fri'],
      notificationTitle: '🏋️ Ready for today\'s workout?',
      notificationMessage: 'Let\'s move! Stay consistent with your daily goal.',
      preWorkoutAlert: true,
      postWorkoutAlert: true,
    );
  }

  factory WorkoutReminderModel.fromJson(Map<String, dynamic> json) {
    return WorkoutReminderModel(
      enabled: json['enabled'] as bool? ?? true,
      time: json['time'] as String? ?? '05:30 PM',
      repeatDays: (json['repeatDays'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          ['Mon', 'Wed', 'Fri'],
      notificationTitle: json['notificationTitle'] as String? ?? '🏋️ Ready for today\'s workout?',
      notificationMessage: json['notificationMessage'] as String? ?? 'Let\'s move!',
      preWorkoutAlert: json['preWorkoutAlert'] as bool? ?? true,
      postWorkoutAlert: json['postWorkoutAlert'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'enabled': enabled,
      'time': time,
      'repeatDays': repeatDays,
      'notificationTitle': notificationTitle,
      'notificationMessage': notificationMessage,
      'preWorkoutAlert': preWorkoutAlert,
      'postWorkoutAlert': postWorkoutAlert,
    };
  }
}
