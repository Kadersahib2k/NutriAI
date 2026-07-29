import 'package:flutter/material.dart';

enum ReminderErrorType {
  permissionDenied,
  invalidTime,
  schedulingFailure,
  syncFailure,
  duplicateReminder,
}

class ReminderErrorGuidance {
  final String title;
  final String message;
  final String actionLabel;
  final IconData icon;
  final Color color;

  const ReminderErrorGuidance({
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.icon,
    required this.color,
  });
}

class ReminderErrorHandler {
  static ReminderErrorGuidance getGuidance(ReminderErrorType type, {String? customDetail}) {
    switch (type) {
      case ReminderErrorType.permissionDenied:
        return const ReminderErrorGuidance(
          title: 'Notification Permissions Required 🔔',
          message: 'NutriAI needs notification permission to send your meal, water, and workout alerts. Please enable notifications in your phone Settings.',
          actionLabel: 'Open System Settings',
          icon: Icons.notifications_off_rounded,
          color: Color(0xFFF97316),
        );

      case ReminderErrorType.invalidTime:
        return ReminderErrorGuidance(
          title: 'Invalid Reminder Time ⏰',
          message: customDetail ?? 'The selected time format is invalid. Please pick a valid time between 12:00 AM and 11:59 PM.',
          actionLabel: 'Pick Valid Time',
          icon: Icons.access_time_filled_rounded,
          color: const Color(0xFFEF4444),
        );

      case ReminderErrorType.schedulingFailure:
        return ReminderErrorGuidance(
          title: 'Reminder Schedule Failed ⚠️',
          message: customDetail ?? 'Could not register local notification schedule with device OS. Please verify battery saver settings or restart local notifications.',
          actionLabel: 'Retry Scheduling',
          icon: Icons.event_busy_rounded,
          color: const Color(0xFFEF4444),
        );

      case ReminderErrorType.syncFailure:
        return ReminderErrorGuidance(
          title: 'Cloud Sync Failed (Offline Mode) ☁️',
          message: customDetail ?? 'Your reminder settings were saved locally on this device. Cloud sync to Firestore will resume automatically when online.',
          actionLabel: 'Keep Saved Locally',
          icon: Icons.cloud_off_rounded,
          color: const Color(0xFF3B82F6),
        );

      case ReminderErrorType.duplicateReminder:
        return ReminderErrorGuidance(
          title: 'Duplicate Reminder Detected 👯',
          message: customDetail ?? 'You already have an active reminder scheduled for this exact time. Please choose a different time slot.',
          actionLabel: 'Change Time Slot',
          icon: Icons.copy_rounded,
          color: const Color(0xFFF59E0B),
        );
    }
  }

  /// Displays a helpful guidance modal bottom sheet for any reminder error
  static void showErrorModal(
    BuildContext context,
    ReminderErrorType errorType, {
    String? customDetail,
    VoidCallback? onActionPressed,
  }) {
    final guidance = getGuidance(errorType, customDetail: customDetail);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: guidance.color.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(guidance.icon, color: guidance.color, size: 36),
              ),
              const SizedBox(height: 16),
              Text(
                guidance.title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                guidance.message,
                style: TextStyle(
                  fontSize: 13,
                  color: isDark ? Colors.grey[400] : const Color(0xFF64748B),
                  height: 1.4,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    if (onActionPressed != null) {
                      onActionPressed();
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: guidance.color,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    guidance.actionLabel,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// Validates time string format
  static bool validateReminderTime(String timeStr) {
    if (timeStr.isEmpty) return false;
    final regex = RegExp(r'^([0-1]?[0-9]|2[0-3]):[0-5][0-9]\s?(AM|PM|am|pm)?$');
    return regex.hasMatch(timeStr.trim());
  }

  /// Checks if time slot already exists in list
  static bool isDuplicateTime(List<String> existingTimes, String newTime) {
    final normalizedNew = newTime.trim().toLowerCase();
    return existingTimes.any((t) => t.trim().toLowerCase() == normalizedNew);
  }
}
