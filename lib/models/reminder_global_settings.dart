class ReminderGlobalSettings {
  final String sound; // 'default', 'gentle_chime', 'energetic', 'silent'
  final bool vibrationEnabled;
  final String vibrationPattern; // 'standard', 'strong', 'pulse'
  final bool quietHoursEnabled;
  final String quietHoursStart; // e.g. '22:00'
  final String quietHoursEnd; // e.g. '07:00'
  final String timeFormat; // '12h' or '24h'
  final String timeZoneMode; // 'device_default', 'auto_detect', 'manual'
  final String selectedTimeZone; // e.g. 'UTC+05:30 (IST)'
  final bool dailySummaryEnabled;
  final String dailySummaryTime; // e.g. '20:00'
  final bool weeklyReportEnabled;
  final String weeklyReportDay; // e.g. 'Sunday'
  final String weeklyReportTime; // e.g. '18:00'

  ReminderGlobalSettings({
    required this.sound,
    required this.vibrationEnabled,
    required this.vibrationPattern,
    required this.quietHoursEnabled,
    required this.quietHoursStart,
    required this.quietHoursEnd,
    required this.timeFormat,
    required this.timeZoneMode,
    required this.selectedTimeZone,
    required this.dailySummaryEnabled,
    required this.dailySummaryTime,
    required this.weeklyReportEnabled,
    required this.weeklyReportDay,
    required this.weeklyReportTime,
  });

  ReminderGlobalSettings copyWith({
    String? sound,
    bool? vibrationEnabled,
    String? vibrationPattern,
    bool? quietHoursEnabled,
    String? quietHoursStart,
    String? quietHoursEnd,
    String? timeFormat,
    String? timeZoneMode,
    String? selectedTimeZone,
    bool? dailySummaryEnabled,
    String? dailySummaryTime,
    bool? weeklyReportEnabled,
    String? weeklyReportDay,
    String? weeklyReportTime,
  }) {
    return ReminderGlobalSettings(
      sound: sound ?? this.sound,
      vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
      vibrationPattern: vibrationPattern ?? this.vibrationPattern,
      quietHoursEnabled: quietHoursEnabled ?? this.quietHoursEnabled,
      quietHoursStart: quietHoursStart ?? this.quietHoursStart,
      quietHoursEnd: quietHoursEnd ?? this.quietHoursEnd,
      timeFormat: timeFormat ?? this.timeFormat,
      timeZoneMode: timeZoneMode ?? this.timeZoneMode,
      selectedTimeZone: selectedTimeZone ?? this.selectedTimeZone,
      dailySummaryEnabled: dailySummaryEnabled ?? this.dailySummaryEnabled,
      dailySummaryTime: dailySummaryTime ?? this.dailySummaryTime,
      weeklyReportEnabled: weeklyReportEnabled ?? this.weeklyReportEnabled,
      weeklyReportDay: weeklyReportDay ?? this.weeklyReportDay,
      weeklyReportTime: weeklyReportTime ?? this.weeklyReportTime,
    );
  }

  factory ReminderGlobalSettings.defaultSettings() {
    return ReminderGlobalSettings(
      sound: 'default',
      vibrationEnabled: true,
      vibrationPattern: 'standard',
      quietHoursEnabled: true,
      quietHoursStart: '22:00',
      quietHoursEnd: '07:00',
      timeFormat: '12h',
      timeZoneMode: 'device_default',
      selectedTimeZone: 'UTC+05:30 (IST)',
      dailySummaryEnabled: true,
      dailySummaryTime: '20:00',
      weeklyReportEnabled: true,
      weeklyReportDay: 'Sunday',
      weeklyReportTime: '18:00',
    );
  }

  factory ReminderGlobalSettings.fromJson(Map<String, dynamic> json) {
    return ReminderGlobalSettings(
      sound: json['sound'] as String? ?? 'default',
      vibrationEnabled: json['vibrationEnabled'] as bool? ?? true,
      vibrationPattern: json['vibrationPattern'] as String? ?? 'standard',
      quietHoursEnabled: json['quietHoursEnabled'] as bool? ?? true,
      quietHoursStart: json['quietHoursStart'] as String? ?? '22:00',
      quietHoursEnd: json['quietHoursEnd'] as String? ?? '07:00',
      timeFormat: json['timeFormat'] as String? ?? '12h',
      timeZoneMode: json['timeZoneMode'] as String? ?? 'device_default',
      selectedTimeZone: json['selectedTimeZone'] as String? ?? 'UTC+05:30 (IST)',
      dailySummaryEnabled: json['dailySummaryEnabled'] as bool? ?? true,
      dailySummaryTime: json['dailySummaryTime'] as String? ?? '20:00',
      weeklyReportEnabled: json['weeklyReportEnabled'] as bool? ?? true,
      weeklyReportDay: json['weeklyReportDay'] as String? ?? 'Sunday',
      weeklyReportTime: json['weeklyReportTime'] as String? ?? '18:00',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'sound': sound,
      'vibrationEnabled': vibrationEnabled,
      'vibrationPattern': vibrationPattern,
      'quietHoursEnabled': quietHoursEnabled,
      'quietHoursStart': quietHoursStart,
      'quietHoursEnd': quietHoursEnd,
      'timeFormat': timeFormat,
      'timeZoneMode': timeZoneMode,
      'selectedTimeZone': selectedTimeZone,
      'dailySummaryEnabled': dailySummaryEnabled,
      'dailySummaryTime': dailySummaryTime,
      'weeklyReportEnabled': weeklyReportEnabled,
      'weeklyReportDay': weeklyReportDay,
      'weeklyReportTime': weeklyReportTime,
      'updatedAt': DateTime.now().toIso8601String(),
    };
  }
}
