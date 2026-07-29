import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/habit_calendar_day_model.dart';

class HabitCalendarController extends ChangeNotifier {
  DateTime _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month, 1);
  Map<String, HabitCalendarDay> _monthData = {};
  bool _isLoading = true;

  DateTime get selectedMonth => _selectedMonth;
  Map<String, HabitCalendarDay> get monthData => _monthData;
  bool get isLoading => _isLoading;

  Future<void> init() async {
    _isLoading = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = prefs.getString('nutri_ai_habit_calendar_data');
      if (jsonString != null && jsonString.isNotEmpty) {
        final Map<String, dynamic> jsonMap = jsonDecode(jsonString);
        _monthData = jsonMap.map((key, value) => MapEntry(key, HabitCalendarDay.fromJson(value as Map<String, dynamic>)));
      } else {
        _monthData = HabitCalendarDay.generateSampleMonthData(_selectedMonth);
      }
    } catch (e) {
      debugPrint('HabitCalendarController: Error loading calendar - $e');
      _monthData = HabitCalendarDay.generateSampleMonthData(_selectedMonth);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _saveToStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonMap = _monthData.map((key, value) => MapEntry(key, value.toJson()));
      await prefs.setString('nutri_ai_habit_calendar_data', jsonEncode(jsonMap));
    } catch (e) {
      debugPrint('HabitCalendarController: Error saving calendar - $e');
    }
  }

  void changeMonth(int monthOffset) {
    _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month + monthOffset, 1);
    
    // Ensure month data exists
    final sampleMap = HabitCalendarDay.generateSampleMonthData(_selectedMonth);
    for (var entry in sampleMap.entries) {
      _monthData.putIfAbsent(entry.key, () => entry.value);
    }

    notifyListeners();
    _saveToStorage();
  }

  HabitCalendarDay getDayData(DateTime date) {
    final dateStr = date.toIso8601String().split('T').first;
    return _monthData[dateStr] ??
        HabitCalendarDay(
          date: date,
          mealsLogged: false,
          waterGoalMet: false,
          workoutLogged: false,
          weightLogged: false,
          aiCoachUsed: false,
          habitScore: 0,
        );
  }

  Future<void> updateDayHabits(
    DateTime date, {
    bool? meals,
    bool? water,
    bool? workout,
    bool? weight,
    bool? ai,
  }) async {
    final current = getDayData(date);
    final updated = current.copyWith(
      mealsLogged: meals,
      waterGoalMet: water,
      workoutLogged: workout,
      weightLogged: weight,
      aiCoachUsed: ai,
    );

    _monthData[current.dateString] = updated;
    notifyListeners();
    await _saveToStorage();
  }
}

final HabitCalendarController habitCalendarController = HabitCalendarController();
