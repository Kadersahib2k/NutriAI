import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/habit_reminder.dart';
import '../services/notification_service.dart';

class ReminderController extends ChangeNotifier {
  List<HabitReminder> _reminders = HabitReminder.getDefaultReminders();
  bool _masterEnabled = true;
  bool _isLoading = true;

  List<HabitReminder> get reminders => List.unmodifiable(_reminders);
  bool get masterEnabled => _masterEnabled;
  bool get isLoading => _isLoading;

  int get activeCount => _masterEnabled ? _reminders.where((r) => r.enabled).length : 0;
  int get totalCount => _reminders.length;

  Future<void> init() async {
    _isLoading = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      _masterEnabled = prefs.getBool('reminders_master_enabled') ?? true;

      final jsonString = prefs.getString('nutri_ai_habit_reminders');
      if (jsonString != null && jsonString.isNotEmpty) {
        final List<dynamic> jsonList = jsonDecode(jsonString);
        final loadedReminders = jsonList.map((e) => HabitReminder.fromJson(e as Map<String, dynamic>)).toList();
        
        // Merge loaded reminders with default items in case missing new categories
        final defaults = HabitReminder.getDefaultReminders();
        final Map<String, HabitReminder> map = {for (var r in loadedReminders) r.id: r};
        
        _reminders = defaults.map((d) {
          return map[d.id] ?? d;
        }).toList();
      } else {
        _reminders = HabitReminder.getDefaultReminders();
      }
    } catch (e) {
      debugPrint('ReminderController: Error loading saved reminders - $e');
      _reminders = HabitReminder.getDefaultReminders();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _saveToStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('reminders_master_enabled', _masterEnabled);
      final jsonList = _reminders.map((r) => r.toJson()).toList();
      await prefs.setString('nutri_ai_habit_reminders', jsonEncode(jsonList));
      
      // Update notification service scheduler
      _syncNotificationScheduler();
    } catch (e) {
      debugPrint('ReminderController: Error saving reminders - $e');
    }
  }

  void _syncNotificationScheduler() {
    NotificationService.instance.syncHabitReminders(
      reminders: _reminders,
      masterEnabled: _masterEnabled,
    );
  }

  Future<void> toggleMaster(bool enabled) async {
    if (_masterEnabled == enabled) return; // Skip redundant state updates & I/O work
    _masterEnabled = enabled;
    notifyListeners();
    await _saveToStorage();
  }

  Future<void> toggleReminder(String id, bool enabled) async {
    final index = _reminders.indexWhere((r) => r.id == id);
    if (index != -1 && _reminders[index].enabled != enabled) {
      _reminders[index] = _reminders[index].copyWith(enabled: enabled);
      notifyListeners();
      await _saveToStorage();
    }
  }

  Future<void> updateReminder(HabitReminder updated) async {
    final index = _reminders.indexWhere((r) => r.id == updated.id);
    if (index != -1) {
      final current = _reminders[index];
      if (current.enabled == updated.enabled &&
          current.time == updated.time &&
          current.title == updated.title &&
          listEquals(current.repeatDays, updated.repeatDays)) {
        return; // Skip redundant background work & I/O
      }
      _reminders[index] = updated;
      notifyListeners();
      await _saveToStorage();
    }
  }

  HabitReminder? getReminderById(String id) {
    try {
      return _reminders.firstWhere((r) => r.id == id);
    } catch (_) {
      return null;
    }
  }
}

final ReminderController reminderController = ReminderController();
