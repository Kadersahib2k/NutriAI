import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/habit_tracker_model.dart';

class HabitTrackerController extends ChangeNotifier {
  List<HabitTrackerItem> _habits = HabitTrackerItem.getDefaultHabits();
  bool _isLoading = true;

  List<HabitTrackerItem> get habits => List.unmodifiable(_habits);
  bool get isLoading => _isLoading;

  int get completedTodayCount => _habits.where((h) => h.isCompletedToday).length;
  int get totalHabitsCount => _habits.length;

  double get dailyCompletionPercent {
    if (_habits.isEmpty) return 0.0;
    return completedTodayCount / _habits.length;
  }

  double get weeklyCompletionPercent {
    if (_habits.isEmpty) return 0.0;
    final totalWeeklyDone = _habits.fold(0, (acc, item) => acc + item.weeklyCount);
    const totalWeeklyTarget = 6 * 7; // 6 habits * 7 days
    return (totalWeeklyDone / totalWeeklyTarget).clamp(0.0, 1.0);
  }

  double get monthlyCompletionPercent {
    if (_habits.isEmpty) return 0.0;
    final totalMonthlyDone = _habits.fold(0, (acc, item) => acc + item.monthlyCount);
    const totalMonthlyTarget = 6 * 30; // 6 habits * 30 days
    return (totalMonthlyDone / totalMonthlyTarget).clamp(0.0, 1.0);
  }

  Future<void> init() async {
    _isLoading = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = prefs.getString('nutri_ai_habit_tracker_data');
      if (jsonString != null && jsonString.isNotEmpty) {
        final List<dynamic> jsonList = jsonDecode(jsonString);
        final loaded = jsonList.map((e) => HabitTrackerItem.fromJson(e as Map<String, dynamic>)).toList();

        // Merge defaults with loaded items to ensure all 6 habits exist
        final defaults = HabitTrackerItem.getDefaultHabits();
        final Map<HabitType, HabitTrackerItem> map = {for (var item in loaded) item.type: item};
        _habits = defaults.map((d) => map[d.type] ?? d).toList();
      } else {
        _habits = HabitTrackerItem.getDefaultHabits();
      }
    } catch (e) {
      debugPrint('HabitTrackerController: Error loading habits - $e');
      _habits = HabitTrackerItem.getDefaultHabits();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _saveToStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonList = _habits.map((e) => e.toJson()).toList();
      await prefs.setString('nutri_ai_habit_tracker_data', jsonEncode(jsonList));
    } catch (e) {
      debugPrint('HabitTrackerController: Error saving habits - $e');
    }
  }

  Future<void> toggleHabitToday(HabitType type) async {
    final index = _habits.indexWhere((h) => h.type == type);
    if (index != -1) {
      final item = _habits[index];
      final newStatus = !item.isCompletedToday;
      final newWeekly = newStatus ? (item.weeklyCount + 1).clamp(0, 7) : (item.weeklyCount - 1).clamp(0, 7);
      final newMonthly = newStatus ? (item.monthlyCount + 1).clamp(0, 30) : (item.monthlyCount - 1).clamp(0, 30);

      _habits[index] = item.copyWith(
        isCompletedToday: newStatus,
        weeklyCount: newWeekly,
        monthlyCount: newMonthly,
      );

      notifyListeners();
      await _saveToStorage();
    }
  }
}

final HabitTrackerController habitTrackerController = HabitTrackerController();
