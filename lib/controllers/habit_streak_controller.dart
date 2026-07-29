import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/habit_streak_model.dart';
import '../services/habit_streak_engine.dart';

class HabitStreakController extends ChangeNotifier {
  List<StreakItem> _streaks = StreakItem.getDefaultStreaks();
  bool _isLoading = true;

  List<StreakItem> get streaks => List.unmodifiable(_streaks);
  bool get isLoading => _isLoading;

  StreakItem? getStreak(StreakCategory category) {
    try {
      return _streaks.firstWhere((s) => s.category == category);
    } catch (_) {
      return null;
    }
  }

  Future<void> init() async {
    _isLoading = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = prefs.getString('nutri_ai_habit_streaks_data');
      if (jsonString != null && jsonString.isNotEmpty) {
        final List<dynamic> jsonList = jsonDecode(jsonString);
        final loaded = jsonList.map((e) => StreakItem.fromJson(e as Map<String, dynamic>)).toList();

        final defaults = StreakItem.getDefaultStreaks();
        final Map<StreakCategory, StreakItem> map = {for (var item in loaded) item.category: item};
        _streaks = defaults.map((d) => map[d.category] ?? d).toList();
      } else {
        _streaks = StreakItem.getDefaultStreaks();
      }

      // Run automatic streak evaluation & reset engine
      _streaks = HabitStreakEngine.instance.evaluateAndResetStreaks(_streaks);
      await _saveToStorage();
    } catch (e) {
      debugPrint('HabitStreakController: Error initializing streaks - $e');
      _streaks = StreakItem.getDefaultStreaks();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _saveToStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonList = _streaks.map((e) => e.toJson()).toList();
      await prefs.setString('nutri_ai_habit_streaks_data', jsonEncode(jsonList));
    } catch (e) {
      debugPrint('HabitStreakController: Error saving streaks - $e');
    }
  }

  Future<void> recordStreakActivity(StreakCategory category) async {
    final index = _streaks.indexWhere((s) => s.category == category);
    if (index != -1) {
      _streaks[index] = HabitStreakEngine.instance.recordActivity(_streaks[index]);
      notifyListeners();
      await _saveToStorage();
    }
  }
}

final HabitStreakController habitStreakController = HabitStreakController();
