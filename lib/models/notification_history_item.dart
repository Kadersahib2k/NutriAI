class NotificationHistoryItem {
  final String id;
  final String title;
  final String message;
  final DateTime timeSent;
  final bool opened;
  final String category; // 'meals', 'water', 'workout', 'weightCheck', 'ai_tips'
  final String targetRoute;

  NotificationHistoryItem({
    required this.id,
    required this.title,
    required this.message,
    required this.timeSent,
    required this.opened,
    required this.category,
    required this.targetRoute,
  });

  NotificationHistoryItem copyWith({
    bool? opened,
  }) {
    return NotificationHistoryItem(
      id: id,
      title: title,
      message: message,
      timeSent: timeSent,
      opened: opened ?? this.opened,
      category: category,
      targetRoute: targetRoute,
    );
  }

  factory NotificationHistoryItem.fromJson(Map<String, dynamic> json) {
    return NotificationHistoryItem(
      id: json['id'] as String,
      title: json['title'] as String,
      message: json['message'] as String,
      timeSent: DateTime.parse(json['timeSent'] as String),
      opened: json['opened'] as bool? ?? false,
      category: json['category'] as String? ?? 'general',
      targetRoute: json['targetRoute'] as String? ?? '/reminders',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'message': message,
      'timeSent': timeSent.toIso8601String(),
      'opened': opened,
      'category': category,
      'targetRoute': targetRoute,
    };
  }

  static List<NotificationHistoryItem> getDefaultHistory() {
    final now = DateTime.now();
    return [
      NotificationHistoryItem(
        id: 'hist_1',
        title: '🍳 Time for Breakfast!',
        message: 'Fuel your body with a healthy meal to kickstart your morning.',
        timeSent: now.subtract(const Duration(hours: 4)),
        opened: true,
        category: 'meals',
        targetRoute: '/food',
      ),
      NotificationHistoryItem(
        id: 'hist_2',
        title: '💧 Hydration Goal Alert',
        message: 'Time to drink 250 ml of water. Keep up your daily goal!',
        timeSent: now.subtract(const Duration(hours: 2)),
        opened: false,
        category: 'water',
        targetRoute: '/water',
      ),
      NotificationHistoryItem(
        id: 'hist_3',
        title: '🔥 5-Day Logging Streak!',
        message: 'You\'ve logged meals for 5 days! Keep going!',
        timeSent: now.subtract(const Duration(hours: 1)),
        opened: false,
        category: 'ai_tips',
        targetRoute: '/ai-chat',
      ),
      NotificationHistoryItem(
        id: 'hist_4',
        title: '🏋️ Ready for today\'s workout?',
        message: 'Let\'s move! Stay consistent with your daily goal.',
        timeSent: now.subtract(const Duration(minutes: 30)),
        opened: false,
        category: 'workout',
        targetRoute: '/exercise',
      ),
    ];
  }
}
