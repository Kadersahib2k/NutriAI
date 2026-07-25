import 'dart:async';
import 'package:flutter/material.dart';
import '../models/exercise_log.dart';
import '../models/exercise_activity.dart';
import '../repositories/exercise_repository.dart';
import '../utils/exercise_calculator.dart';
import '../controllers/dashboard_controller.dart';

class ExerciseController extends ChangeNotifier {
  final ExerciseRepository _exerciseRepository = ExerciseRepository();

  String? _currentUid;
  DateTime _selectedDate = DateTime.now();
  String _selectedCategory = 'All';
  int _historyRangeDays = 7;
  bool _isLoading = true;

  // Daily Workout Goals
  int _targetWorkoutMinutes = 45;
  double _targetCaloriesBurned = 350.0;
  int _targetWorkoutCount = 1;

  List<ExerciseLog> _selectedDateLogs = [];
  List<ExerciseLog> _historyLogs = [];

  StreamSubscription? _logsSubscription;
  StreamSubscription? _historySubscription;

  // Getters
  DateTime get selectedDate => _selectedDate;
  String get selectedCategory => _selectedCategory;
  int get historyRangeDays => _historyRangeDays;
  bool get isLoading => _isLoading;

  int get targetWorkoutMinutes => _targetWorkoutMinutes;
  double get targetCaloriesBurned => _targetCaloriesBurned;
  int get targetWorkoutCount => _targetWorkoutCount;

  List<ExerciseLog> get selectedDateLogs => _selectedDateLogs;

  List<ExerciseLog> get filteredLogs {
    if (_selectedCategory == 'All') return _selectedDateLogs;
    return _selectedDateLogs.where((log) => log.category == _selectedCategory).toList();
  }

  List<ExerciseLog> get historyLogs => _historyLogs;

  bool get isSelectedDateToday {
    final now = DateTime.now();
    return _selectedDate.year == now.year &&
        _selectedDate.month == now.month &&
        _selectedDate.day == now.day;
  }

  Map<String, dynamic> get stats => ExerciseCalculator.aggregateWorkoutStats(_selectedDateLogs);

  Map<String, dynamic> get historyStats => ExerciseCalculator.aggregateWorkoutStats(_historyLogs);

  void init(String uid) {
    if (_currentUid == uid) return;
    _currentUid = uid;
    _listenToLogs();
    _listenToHistory();
    _exerciseRepository.syncOfflineQueue(uid);
  }

  void setSelectedDate(DateTime date) {
    if (_selectedDate.year == date.year &&
        _selectedDate.month == date.month &&
        _selectedDate.day == date.day) {
      return;
    }
    _selectedDate = date;
    _listenToLogs();
    notifyListeners();
  }

  void setSelectedCategory(String category) {
    _selectedCategory = category;
    notifyListeners();
  }

  void setHistoryRangeDays(int days) {
    _historyRangeDays = days;
    _listenToHistory();
    notifyListeners();
  }

  void setDailyWorkoutGoals({
    required int targetMinutes,
    required double targetCalories,
    required int targetCount,
  }) {
    _targetWorkoutMinutes = targetMinutes;
    _targetCaloriesBurned = targetCalories;
    _targetWorkoutCount = targetCount;
    notifyListeners();
  }

  void _listenToLogs() {
    final uid = _currentUid;
    if (uid == null) return;

    _logsSubscription?.cancel();
    _isLoading = true;
    notifyListeners();

    _logsSubscription = _exerciseRepository.getExerciseLogsForDay(uid, _selectedDate).listen(
      (logs) {
        _selectedDateLogs = logs;
        _isLoading = false;
        notifyListeners();
      },
      onError: (e) {
        debugPrint('Error listening to exercise logs: $e');
        _isLoading = false;
        notifyListeners();
      },
    );
  }

  void _listenToHistory() {
    final uid = _currentUid;
    if (uid == null) return;

    _historySubscription?.cancel();
    final now = DateTime.now();
    final startDate = now.subtract(Duration(days: _historyRangeDays - 1));

    _historySubscription = _exerciseRepository.getExerciseLogsForDateRange(uid, startDate, now).listen(
      (logs) {
        _historyLogs = logs;
        notifyListeners();
      },
      onError: (e) {
        debugPrint('Error listening to exercise history: $e');
      },
    );
  }

  Future<void> logExercise(ExerciseLog log) async {
    final uid = _currentUid;
    if (uid == null) return;
    await _exerciseRepository.addExerciseLog(uid, log);
  }

  Future<void> updateExercise(ExerciseLog log) async {
    final uid = _currentUid;
    if (uid == null) return;
    await _exerciseRepository.updateExerciseLog(uid, log);
  }

  Future<void> deleteExercise(String logId, [DateTime? logDate]) async {
    final uid = _currentUid;
    if (uid == null) return;
    await _exerciseRepository.deleteExerciseLog(uid, logId, logDate);
  }

  /// Calculate calories burned for a selected exercise activity and duration
  double calculateCalories({
    required ExerciseActivity activity,
    required String intensity,
    required int durationMinutes,
    double? userWeightKg,
  }) {
    final met = activity.getMetForIntensity(intensity);
    final weight = userWeightKg ?? dashboardController.currentWeight ?? 70.0;
    return ExerciseCalculator.calculateCaloriesBurned(
      met: met,
      weightKg: weight,
      durationMinutes: durationMinutes,
    );
  }

  /// Generate AI Fitness Recommendations for active user context
  List<Map<String, dynamic>> getAIRecommendations() {
    return ExerciseCalculator.generateWorkoutInsights(
      todayLogs: _selectedDateLogs,
      recentLogs: _historyLogs,
      consumedCalories: dashboardController.consumedCalories,
      targetCalories: dashboardController.targetCalories,
      burnedCalories: dashboardController.burnedCalories,
      userGoal: dashboardController.userGoal,
    );
  }

  @override
  void dispose() {
    _logsSubscription?.cancel();
    _historySubscription?.cancel();
    super.dispose();
  }
}
