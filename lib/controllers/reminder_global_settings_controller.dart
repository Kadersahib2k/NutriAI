import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/reminder_global_settings.dart';
import '../services/notification_service.dart';

class ReminderGlobalSettingsController extends ChangeNotifier {
  ReminderGlobalSettings _settings = ReminderGlobalSettings.defaultSettings();
  bool _isLoading = true;
  bool _isSyncingCloud = false;

  ReminderGlobalSettings get settings => _settings;
  bool get isLoading => _isLoading;
  bool get isSyncingCloud => _isSyncingCloud;

  Future<void> init() async {
    _isLoading = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = prefs.getString('nutri_ai_reminder_global_settings');
      if (jsonString != null && jsonString.isNotEmpty) {
        final Map<String, dynamic> jsonMap = jsonDecode(jsonString);
        _settings = ReminderGlobalSettings.fromJson(jsonMap);
      } else {
        _settings = ReminderGlobalSettings.defaultSettings();
      }

      // Attempt background sync from Firestore
      _fetchFromFirestore();
    } catch (e) {
      debugPrint('ReminderGlobalSettingsController: Error initializing settings - $e');
      _settings = ReminderGlobalSettings.defaultSettings();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _fetchFromFirestore() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .collection('settings')
            .doc('reminders')
            .get();

        if (doc.exists && doc.data() != null) {
          _settings = ReminderGlobalSettings.fromJson(doc.data()!);
          await _saveToLocalCache();
          notifyListeners();
        }
      }
    } catch (e) {
      debugPrint('ReminderGlobalSettingsController: Firestore sync error - $e');
    }
  }

  Future<void> _saveToLocalCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('nutri_ai_reminder_global_settings', jsonEncode(_settings.toJson()));
    } catch (e) {
      debugPrint('ReminderGlobalSettingsController: Error caching settings - $e');
    }
  }

  Future<bool> saveSettings(ReminderGlobalSettings updatedSettings) async {
    _settings = updatedSettings;
    _isSyncingCloud = true;
    notifyListeners();

    await _saveToLocalCache();
    await _syncSummariesWithNotificationService();

    bool firestoreSuccess = false;
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .collection('settings')
            .doc('reminders')
            .set(_settings.toJson(), SetOptions(merge: true));
        firestoreSuccess = true;
        debugPrint('ReminderGlobalSettingsController: Persisted settings to Firestore.');
      }
    } catch (e) {
      debugPrint('ReminderGlobalSettingsController: Error saving to Firestore - $e');
    } finally {
      _isSyncingCloud = false;
      notifyListeners();
    }

    return firestoreSuccess;
  }

  Future<void> _syncSummariesWithNotificationService() async {
    try {
      if (_settings.dailySummaryEnabled) {
        await NotificationService.instance.scheduleNotification(
          id: 9901,
          title: '📊 Daily Habit & Nutrition Summary',
          body: 'Check out your complete wellness summary for today!',
          categoryId: 'summary',
          time: _settings.dailySummaryTime,
          repeatDays: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
          targetRoute: '/habits/score',
        );
      } else {
        await NotificationService.instance.cancelNotification(9901);
      }

      if (_settings.weeklyReportEnabled) {
        await NotificationService.instance.scheduleNotification(
          id: 9902,
          title: '🗓️ Weekly Nutrition & Habit Report',
          body: 'Your weekly progress report is ready. See how you performed!',
          categoryId: 'summary',
          time: _settings.weeklyReportTime,
          repeatDays: [_settings.weeklyReportDay.substring(0, 3)],
          targetRoute: '/habits/calendar',
        );
      } else {
        await NotificationService.instance.cancelNotification(9902);
      }
    } catch (e) {
      debugPrint('ReminderGlobalSettingsController: Error syncing notification schedules - $e');
    }
  }
}

final ReminderGlobalSettingsController reminderGlobalSettingsController = ReminderGlobalSettingsController();
