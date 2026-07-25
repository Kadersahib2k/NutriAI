class ReminderSettings {
  final bool enabled;
  final String startTime;
  final String endTime;
  final int intervalHours;

  ReminderSettings({
    required this.enabled,
    required this.startTime,
    required this.endTime,
    required this.intervalHours,
  });

  factory ReminderSettings.defaultSettings() {
    return ReminderSettings(
      enabled: false,
      startTime: '08:00',
      endTime: '20:00',
      intervalHours: 2,
    );
  }

  factory ReminderSettings.fromJson(Map<String, dynamic> json) {
    return ReminderSettings(
      enabled: json['enabled'] as bool? ?? false,
      startTime: json['startTime'] as String? ?? '08:00',
      endTime: json['endTime'] as String? ?? '20:00',
      intervalHours: json['intervalHours'] as int? ?? 2,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'enabled': enabled,
      'startTime': startTime,
      'endTime': endTime,
      'intervalHours': intervalHours,
    };
  }
}
