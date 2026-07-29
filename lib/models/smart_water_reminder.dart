class SmartWaterReminder {
  final bool enabled;
  final int intervalMinutes; // 30, 60, 120, 180
  final bool pauseOnGoalReached;
  final bool quietHoursEnabled;
  final String quietHoursStart; // e.g. "22:00"
  final String quietHoursEnd; // e.g. "07:00"
  final String activeStartTime; // e.g. "08:00"
  final String activeEndTime; // e.g. "20:00"
  final int portionSizeMl; // e.g. 250
  final String customMessage;
  final String? lastGoalReachedDate; // e.g. "2026-07-29"

  SmartWaterReminder({
    required this.enabled,
    required this.intervalMinutes,
    required this.pauseOnGoalReached,
    required this.quietHoursEnabled,
    required this.quietHoursStart,
    required this.quietHoursEnd,
    required this.activeStartTime,
    required this.activeEndTime,
    required this.portionSizeMl,
    required this.customMessage,
    this.lastGoalReachedDate,
  });

  String get intervalText {
    if (intervalMinutes < 60) {
      return '$intervalMinutes min';
    } else if (intervalMinutes == 60) {
      return '1 hour';
    } else {
      final hours = intervalMinutes ~/ 60;
      return '$hours hours';
    }
  }

  bool isGoalReachedToday(int currentMl, int targetMl) {
    if (!pauseOnGoalReached) return false;
    final todayStr = DateTime.now().toIso8601String().split('T').first;
    if (lastGoalReachedDate == todayStr) return true;
    return currentMl >= targetMl;
  }

  SmartWaterReminder copyWith({
    bool? enabled,
    int? intervalMinutes,
    bool? pauseOnGoalReached,
    bool? quietHoursEnabled,
    String? quietHoursStart,
    String? quietHoursEnd,
    String? activeStartTime,
    String? activeEndTime,
    int? portionSizeMl,
    String? customMessage,
    String? lastGoalReachedDate,
  }) {
    return SmartWaterReminder(
      enabled: enabled ?? this.enabled,
      intervalMinutes: intervalMinutes ?? this.intervalMinutes,
      pauseOnGoalReached: pauseOnGoalReached ?? this.pauseOnGoalReached,
      quietHoursEnabled: quietHoursEnabled ?? this.quietHoursEnabled,
      quietHoursStart: quietHoursStart ?? this.quietHoursStart,
      quietHoursEnd: quietHoursEnd ?? this.quietHoursEnd,
      activeStartTime: activeStartTime ?? this.activeStartTime,
      activeEndTime: activeEndTime ?? this.activeEndTime,
      portionSizeMl: portionSizeMl ?? this.portionSizeMl,
      customMessage: customMessage ?? this.customMessage,
      lastGoalReachedDate: lastGoalReachedDate ?? this.lastGoalReachedDate,
    );
  }

  factory SmartWaterReminder.defaultSettings() {
    return SmartWaterReminder(
      enabled: true,
      intervalMinutes: 120, // 2 hours default
      pauseOnGoalReached: true,
      quietHoursEnabled: true,
      quietHoursStart: '22:00', // 10 PM
      quietHoursEnd: '07:00', // 7 AM
      activeStartTime: '08:00',
      activeEndTime: '20:00',
      portionSizeMl: 250,
      customMessage: '💧 Drink 250 ml of water to maintain hydration.',
    );
  }

  factory SmartWaterReminder.fromJson(Map<String, dynamic> json) {
    return SmartWaterReminder(
      enabled: json['enabled'] as bool? ?? true,
      intervalMinutes: json['intervalMinutes'] as int? ?? 120,
      pauseOnGoalReached: json['pauseOnGoalReached'] as bool? ?? true,
      quietHoursEnabled: json['quietHoursEnabled'] as bool? ?? true,
      quietHoursStart: json['quietHoursStart'] as String? ?? '22:00',
      quietHoursEnd: json['quietHoursEnd'] as String? ?? '07:00',
      activeStartTime: json['activeStartTime'] as String? ?? '08:00',
      activeEndTime: json['activeEndTime'] as String? ?? '20:00',
      portionSizeMl: json['portionSizeMl'] as int? ?? 250,
      customMessage: json['customMessage'] as String? ?? '💧 Drink 250 ml of water.',
      lastGoalReachedDate: json['lastGoalReachedDate'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'enabled': enabled,
      'intervalMinutes': intervalMinutes,
      'pauseOnGoalReached': pauseOnGoalReached,
      'quietHoursEnabled': quietHoursEnabled,
      'quietHoursStart': quietHoursStart,
      'quietHoursEnd': quietHoursEnd,
      'activeStartTime': activeStartTime,
      'activeEndTime': activeEndTime,
      'portionSizeMl': portionSizeMl,
      'customMessage': customMessage,
      'lastGoalReachedDate': lastGoalReachedDate,
    };
  }
}
