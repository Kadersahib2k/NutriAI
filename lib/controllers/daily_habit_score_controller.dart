import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/daily_habit_score_model.dart';
import '../controllers/dashboard_controller.dart';

class DailyHabitScoreController extends ChangeNotifier {
  DailyHabitScoreModel _score = DailyHabitScoreModel.defaultScore();
  bool _isLoading = true;

  DailyHabitScoreModel get score => _score;
  bool get isLoading => _isLoading;

  Future<void> init() async {
    _isLoading = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = prefs.getString('nutri_ai_daily_habit_score');
      if (jsonString != null && jsonString.isNotEmpty) {
        final Map<String, dynamic> jsonMap = jsonDecode(jsonString);
        _score = DailyHabitScoreModel.fromJson(jsonMap);
      } else {
        _score = DailyHabitScoreModel.defaultScore();
      }
    } catch (e) {
      debugPrint('DailyHabitScoreController: Error loading score - $e');
      _score = DailyHabitScoreModel.defaultScore();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _saveToStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('nutri_ai_daily_habit_score', jsonEncode(_score.toJson()));
    } catch (e) {
      debugPrint('DailyHabitScoreController: Error saving score - $e');
    }
  }

  Future<void> toggleCategory(String categoryKey) async {
    switch (categoryKey) {
      case 'meals':
        _score = _score.copyWith(mealsLogged: !_score.mealsLogged);
        break;
      case 'water':
        _score = _score.copyWith(waterGoalMet: !_score.waterGoalMet);
        break;
      case 'workout':
        _score = _score.copyWith(workoutLogged: !_score.workoutLogged);
        break;
      case 'weight':
        _score = _score.copyWith(weightLogged: !_score.weightLogged);
        break;
      case 'aiCoach':
        _score = _score.copyWith(aiCoachUsed: !_score.aiCoachUsed);
        break;
    }
    notifyListeners();
    await _saveToStorage();
  }

  void reevaluateFromDashboard(DashboardController controller) {
    final bool meals = controller.todayFoodLogs.isNotEmpty;
    final int waterCurrent = controller.todayWaterLogs.fold(0, (acc, item) => acc + item.amountMl);
    final bool water = waterCurrent >= controller.targetWater;
    final bool workout = controller.todayExerciseLogs.isNotEmpty;

    _score = _score.copyWith(
      mealsLogged: meals || _score.mealsLogged,
      waterGoalMet: water || _score.waterGoalMet,
      workoutLogged: workout || _score.workoutLogged,
    );
    notifyListeners();
    _saveToStorage();
  }
}

final DailyHabitScoreController dailyHabitScoreController = DailyHabitScoreController();
