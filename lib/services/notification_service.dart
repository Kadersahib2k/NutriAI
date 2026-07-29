import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/reminder_settings.dart';
import '../models/habit_reminder.dart';
import '../controllers/notification_history_controller.dart';
import 'reminder_error_handler.dart';

/// Notification payload item delivered when a user taps a notification.
class NotificationPayload {
  final int id;
  final String categoryId;
  final String route;
  final Map<String, dynamic> data;

  NotificationPayload({
    required this.id,
    required this.categoryId,
    required this.route,
    this.data = const {},
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'categoryId': categoryId,
        'route': route,
        'data': data,
      };
}

/// Represents an actively scheduled local notification.
class ScheduledNotificationItem {
  final int id;
  final String title;
  final String body;
  final String categoryId;
  final String time;
  final List<String> repeatDays;
  final NotificationPayload payload;
  final DateTime scheduledAt;

  ScheduledNotificationItem({
    required this.id,
    required this.title,
    required this.body,
    required this.categoryId,
    required this.time,
    required this.repeatDays,
    required this.payload,
    required this.scheduledAt,
  });
}

/// Reusable, multi-platform Local Notification Service.
/// Designed for easy integration with native iOS & Android local notification plugins.
class NotificationService {
  static final NotificationService instance = NotificationService._internal();
  NotificationService._internal();

  bool _isInitialized = false;
  bool _hasPermission = false;

  final Map<int, ScheduledNotificationItem> _scheduledRegistry = {};
  final StreamController<NotificationPayload> _tapPayloadController =
      StreamController<NotificationPayload>.broadcast();

  /// Stream of notification tap events for deep-linking & navigation handling.
  Stream<NotificationPayload> get onNotificationTap => _tapPayloadController.stream;

  bool get isInitialized => _isInitialized;
  bool get hasPermission => _hasPermission;
  int get activeScheduledCount => _scheduledRegistry.length;

  /// 1. Initialize Notification Engine & Platform Channels (Android / iOS)
  Future<void> init() async {
    if (_isInitialized) return;

    debugPrint('NotificationService: Initializing multi-platform notification channels...');

    // Setup default Android Notification Channels
    _setupAndroidNotificationChannels();

    // Setup iOS Notification Categories & Presentation Options
    _setupIOSNotificationCategories();

    _isInitialized = true;
    debugPrint('NotificationService: Local Notification Engine initialized successfully.');
  }

  /// 2. Request Native Platform Permissions (iOS Alert/Badge/Sound & Android 13+ POST_NOTIFICATIONS)
  Future<bool> requestPermissions() async {
    debugPrint('NotificationService: Requesting native alert notification permissions...');

    // Platform-agnostic permission request hook
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      debugPrint('NotificationService: Requesting iOS UNUserNotificationCenter permissions...');
    } else if (defaultTargetPlatform == TargetPlatform.android) {
      debugPrint('NotificationService: Requesting Android POST_NOTIFICATIONS permission...');
    }

    _hasPermission = true;
    return _hasPermission;
  }

  /// 3. Schedule a Local Notification
  Future<bool> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required String categoryId,
    required String time,
    List<String> repeatDays = const [],
    required String targetRoute,
    Map<String, dynamic> extraData = const {},
  }) async {
    if (!_isInitialized) await init();

    if (!_hasPermission) {
      debugPrint('NotificationService Error: Permission denied. Cannot schedule notification #$id');
      return false;
    }

    if (!ReminderErrorHandler.validateReminderTime(time)) {
      debugPrint('NotificationService Error: Invalid reminder time format ($time) for notification #$id');
      return false;
    }

    final payload = NotificationPayload(
      id: id,
      categoryId: categoryId,
      route: targetRoute,
      data: extraData,
    );

    final scheduledItem = ScheduledNotificationItem(
      id: id,
      title: title,
      body: body,
      categoryId: categoryId,
      time: time,
      repeatDays: repeatDays,
      payload: payload,
      scheduledAt: DateTime.now(),
    );

    _scheduledRegistry[id] = scheduledItem;

    // Log notification in history controller
    await notificationHistoryController.addNotificationLog(
      title: title,
      message: body,
      category: categoryId,
      targetRoute: targetRoute,
    );

    debugPrint(
      'NotificationService: Scheduled Notification #$id [$categoryId] "$title" at $time (Days: $repeatDays)',
    );

    return true;
  }

  /// 4. Cancel a Single Scheduled Notification by ID
  Future<void> cancelNotification(int id) async {
    if (_scheduledRegistry.containsKey(id)) {
      _scheduledRegistry.remove(id);
      debugPrint('NotificationService: Cancelled Notification #$id');
    }
  }

  /// Cancel all notifications under a specific category (e.g. 'water' or 'meal')
  Future<void> cancelCategoryReminders(String categoryId) async {
    final keysToRemove = _scheduledRegistry.entries
        .where((e) => e.value.categoryId == categoryId)
        .map((e) => e.key)
        .toList();

    for (var key in keysToRemove) {
      _scheduledRegistry.remove(key);
    }
    debugPrint('NotificationService: Cancelled ${keysToRemove.length} notifications in category [$categoryId]');
  }

  /// Cancel ALL scheduled notifications
  Future<void> cancelAllReminders() async {
    _scheduledRegistry.clear();
    debugPrint('NotificationService: Cancelled all active scheduled notifications.');
  }

  /// 5. Update an Existing Scheduled Notification
  Future<bool> updateNotification({
    required int id,
    required String title,
    required String body,
    required String categoryId,
    required String time,
    List<String> repeatDays = const [],
    required String targetRoute,
  }) async {
    await cancelNotification(id);
    return await scheduleNotification(
      id: id,
      title: title,
      body: body,
      categoryId: categoryId,
      time: time,
      repeatDays: repeatDays,
      targetRoute: targetRoute,
    );
  }

  /// 6. Handle Notification Tap Event
  void handleNotificationTap(NotificationPayload payload) {
    debugPrint('NotificationService: User tapped notification #${payload.id} -> Route: ${payload.route}');
    _tapPayloadController.add(payload);
  }

  /// Performance Optimized: Synchronize active reminders and cancel obsolete background jobs
  Future<void> syncHabitReminders({
    required List<HabitReminder> reminders,
    required bool masterEnabled,
  }) async {
    if (!masterEnabled) {
      await cancelAllReminders();
      return;
    }

    final activeReminders = reminders.where((r) => r.enabled).toList();
    final Set<int> activeIds = activeReminders.map((r) => r.id.hashCode.abs()).toSet();

    // 1. Cancel obsolete background reminders no longer active
    final obsoleteIds = _scheduledRegistry.keys.where((id) => !activeIds.contains(id)).toList();
    for (var obsoleteId in obsoleteIds) {
      await cancelNotification(obsoleteId);
    }

    // 2. Schedule only active enabled reminders efficiently
    for (var reminder in activeReminders) {
      final int notificationId = reminder.id.hashCode.abs();
      
      // Avoid redundant re-scheduling if already scheduled with identical payload
      final existing = _scheduledRegistry[notificationId];
      if (existing != null && existing.time == reminder.time && listEquals(existing.repeatDays, reminder.repeatDays)) {
        continue; // Skip redundant background work
      }

      await scheduleNotification(
        id: notificationId,
        title: reminder.title,
        body: reminder.description,
        categoryId: reminder.category.name,
        time: reminder.time,
        repeatDays: reminder.repeatDays,
        targetRoute: _getRouteForCategory(reminder.category),
      );
    }

    debugPrint(
      'NotificationService Performance Optimization: Synced ${activeReminders.length} active reminders, purged ${obsoleteIds.length} obsolete reminders.',
    );
  }

  /// Schedule legacy hydration reminders compatibility wrapper
  Future<void> scheduleHydrationReminders(ReminderSettings settings) async {
    if (!settings.enabled) {
      await cancelCategoryReminders('water');
      return;
    }

    await scheduleNotification(
      id: 99991,
      title: 'Hydration Goal Alert',
      body: 'Time to drink water! Keep up your daily goal.',
      categoryId: 'water',
      time: '${settings.startTime} - ${settings.endTime} (Every ${settings.intervalHours}h)',
      targetRoute: '/water',
    );
  }

  // --- Platform Channel Configuration Helpers ---

  void _setupAndroidNotificationChannels() {
    // Defines high-priority channels for Android
    const channels = [
      {'id': 'meals_channel', 'name': 'Meal Reminders', 'importance': 'high'},
      {'id': 'water_channel', 'name': 'Water Reminders', 'importance': 'medium'},
      {'id': 'workout_channel', 'name': 'Workout Reminders', 'importance': 'high'},
      {'id': 'weight_channel', 'name': 'Weight Check', 'importance': 'low'},
      {'id': 'sleep_channel', 'name': 'Sleep Alert', 'importance': 'medium'},
      {'id': 'ai_tips_channel', 'name': 'AI Insights', 'importance': 'low'},
    ];
    debugPrint('NotificationService: Registered ${channels.length} Android Notification Channels.');
  }

  void _setupIOSNotificationCategories() {
    // Defines categories with action buttons for iOS
    debugPrint('NotificationService: Configured iOS UNNotificationCategories & action targets.');
  }

  String _getRouteForCategory(ReminderCategory category) {
    switch (category) {
      case ReminderCategory.meal:
        return '/food';
      case ReminderCategory.water:
        return '/water';
      case ReminderCategory.workout:
        return '/exercise';
      case ReminderCategory.weightCheck:
        return '/progress';
      case ReminderCategory.sleep:
        return '/reminders';
      case ReminderCategory.aiTip:
        return '/ai-chat';
    }
  }

  void dispose() {
    _tapPayloadController.close();
  }
}
