import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/food_log.dart';
import '../models/water_log.dart';
import '../models/exercise_log.dart';
import '../models/meal_template.dart';
import '../models/favorite_item.dart';
import '../models/scan_history_item.dart';
import '../models/scanner_settings.dart';
import '../repositories/food_repository.dart';
import '../repositories/meal_template_repository.dart';
import '../services/offline_sync_service.dart';
import '../repositories/water_repository.dart';
import '../repositories/exercise_repository.dart';
import '../utils/health_calculator.dart';

class DashboardController extends ChangeNotifier {
  final FoodRepository _foodRepository = FoodRepository();
  final WaterRepository _waterRepository = WaterRepository();
  final ExerciseRepository _exerciseRepository = ExerciseRepository();

  String? _currentUid;
  bool _isLoading = true;

  Map<String, dynamic>? _userProfile;
  List<FoodLog> _todayFoodLogs = [];
  List<WaterLog> _todayWaterLogs = [];
  List<ExerciseLog> _todayExerciseLogs = [];

  StreamSubscription? _userSubscription;
  StreamSubscription? _foodSubscription;
  StreamSubscription? _waterSubscription;
  StreamSubscription? _exerciseSubscription;

  bool _hasError = false;
  String? _errorMessage;

  bool get hasError => _hasError;
  String? get errorMessage => _errorMessage;

  void retry() {
    _hasError = false;
    _errorMessage = null;
    final uid = _currentUid;
    if (uid != null) {
      _currentUid = null; // Force reload
      init(uid);
    }
  }

  Map<String, dynamic>? _dailySummary;
  StreamSubscription? _summarySubscription;

  // Getters
  bool get isLoading => _isLoading;
  String? get currentUid => _currentUid;
  String get userName => _userProfile?['name'] ?? 'User';
  String get userGoal => _userProfile?['goal'] ?? 'Maintain Weight';
  int get userStreak => _userProfile?['streak'] as int? ?? 0;
  int get waterCurrentStreak => _userProfile?['waterCurrentStreak'] as int? ?? 0;
  int get waterBestStreak => _userProfile?['waterBestStreak'] as int? ?? 0;
  String get userActivityLevel => _userProfile?['activityLevel'] ?? 'Sedentary';
  double get targetCalories => _dailySummary != null
      ? (_dailySummary!['caloriesGoal'] as num?)?.toDouble() ?? (_userProfile?['targetCalories'] as num?)?.toDouble() ?? 2000.0
      : (_userProfile?['targetCalories'] as num?)?.toDouble() ?? 2000.0;

  int get exerciseHydrationOffset {
    final activeMinutes = _todayExerciseLogs.fold(0, (acc, log) => acc + log.durationMinutes);
    // Add +350ml extra hydration target per 30 mins of exercise
    return (activeMinutes / 30 * 350).round();
  }

  int get targetWater {
    final baseWater = _dailySummary != null
        ? (_dailySummary!['waterGoal'] as num?)?.toInt() ?? (_userProfile?['targetWater'] as num?)?.toInt() ?? 2500
        : (_userProfile?['targetWater'] as num?)?.toInt() ?? 2500;
    return baseWater + exerciseHydrationOffset;
  }
  
  double get targetCarbs => (targetCalories * 0.50) / 4.0;
  double get targetProtein => (targetCalories * 0.20) / 4.0;
  double get targetFat => (targetCalories * 0.30) / 9.0;
  double get targetFiber => (targetCalories * 14.0) / 1000.0;
  
  List<FoodLog> get todayFoodLogs => _todayFoodLogs;
  List<WaterLog> get todayWaterLogs => _todayWaterLogs;
  List<ExerciseLog> get todayExerciseLogs => _todayExerciseLogs;

  double get consumedCalories => _todayFoodLogs.fold(0.0, (total, item) => total + item.calories);

  double get consumedProtein => _todayFoodLogs.fold(0.0, (total, item) => total + item.protein);

  double get consumedCarbs => _todayFoodLogs.fold(0.0, (total, item) => total + item.carbs);

  double get consumedFat => _todayFoodLogs.fold(0.0, (total, item) => total + item.fat);

  double get consumedFiber => _todayFoodLogs.fold(0.0, (total, item) => total + item.fiber);
  
  int get consumedWater => _todayWaterLogs.fold(0, (total, item) => total + item.amountMl);

  double get burnedCalories => _todayExerciseLogs.fold(0.0, (total, item) => total + item.caloriesBurned);

  double get netCalories => consumedCalories - burnedCalories;
  double get remainingCalories => targetCalories - netCalories;

  double get calorieProgress => targetCalories > 0 ? (consumedCalories / targetCalories) : 0.0;
  double get waterProgress => targetWater > 0 ? (consumedWater / targetWater) : 0.0;

  double? get currentWeight => (_userProfile?['weight'] as num?)?.toDouble();
  double? get goalWeight => (_userProfile?['goalWeight'] as num?)?.toDouble();

  double? get userBmi {
    final weight = currentWeight;
    final height = (_userProfile?['height'] as num?)?.toDouble();
    if (weight == null || height == null || height <= 0) return null;
    final heightInMeters = height / 100.0;
    return weight / (heightInMeters * heightInMeters);
  }

  DateTime? get weightLastUpdated {
    final timestamp = _userProfile?['weightUpdatedAt'] as Timestamp? ?? _userProfile?['updatedAt'] as Timestamp?;
    return timestamp?.toDate();
  }

  Future<void> updateWeight(double newWeight, double goalWeightValue) async {
    final uid = _currentUid;
    if (uid == null) return;
    
    final height = (_userProfile?['height'] as num?)?.toDouble() ?? 170.0;
    final age = _userProfile?['age'] as int? ?? 25;
    final gender = _userProfile?['gender'] as String? ?? 'Male';
    final goal = _userProfile?['goal'] as String? ?? 'Maintain Weight';
    final activityLevel = _userProfile?['activityLevel'] as String? ?? 'Sedentary';
    
    final newTargetCalories = HealthCalculator.calculateTargetCalories(
      weight: newWeight,
      height: height,
      age: age,
      gender: gender,
      goal: goal,
      activityLevel: activityLevel,
    ).toDouble();

    final newTargetWater = HealthCalculator.calculateTargetWater(
      weight: newWeight,
      activityLevel: activityLevel,
    );

    await FirebaseFirestore.instance.collection('users').doc(uid).update({
      'weight': newWeight,
      'goalWeight': goalWeightValue,
      'targetCalories': newTargetCalories,
      'targetWater': newTargetWater,
      'weightUpdatedAt': FieldValue.serverTimestamp(),
    });
  }

  // Initialize and start listening to real-time streams
  void init(String uid) {
    if (_currentUid == uid) return; // Already listening to this user
    
    _currentUid = uid;
    _isLoading = true;
    _hasError = false;
    _errorMessage = null;
    notifyListeners();

    // Try to load cached profile from SharedPreferences immediately
    SharedPreferences.getInstance().then((prefs) {
      final cachedStr = prefs.getString('cached_profile_$uid');
      if (cachedStr != null && _userProfile == null) {
        _userProfile = jsonDecode(cachedStr) as Map<String, dynamic>;
        notifyListeners();
      }
    }).catchError((e) {
      debugPrint('Error loading cached profile: $e');
    });

    // Auto-process offline queue and sync pending items automatically
    OfflineSyncService.processPendingQueue(uid);

    // Cancel old subscriptions if any
    _cancelSubscriptions();

    // 1. Listen to user profile changes
    _userSubscription = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .snapshots()
        .listen((snapshot) {
      if (snapshot.exists) {
        _userProfile = snapshot.data();
        _syncDailySummary();
        SharedPreferences.getInstance().then((prefs) {
          prefs.setString('cached_profile_$uid', jsonEncode(snapshot.data()));
        }).catchError((e) {
          debugPrint('Error saving cached profile: $e');
        });
      }
      _checkLoadingDone();
    }, onError: (e) {
      debugPrint('Error listening to user profile: $e');
      _hasError = true;
      _errorMessage = 'Failed to load user profile. Please check your connection.';
      _checkLoadingDone();
    });

    final today = DateTime.now();
    final dateStr = _formatDateKey(today);

    // 1b. Listen to today's daily summary document
    _summarySubscription = FirebaseFirestore.instance
        .collection('daily_summary')
        .doc(uid)
        .collection('days')
        .doc(dateStr)
        .snapshots()
        .listen((snapshot) {
      if (snapshot.exists) {
        _dailySummary = snapshot.data();
      } else {
        _dailySummary = null;
      }
      notifyListeners();
    }, onError: (e) {
      debugPrint('Error listening to daily summary: $e');
    });

    // 2. Listen to today's food logs
    _foodSubscription = _foodRepository.getFoodLogsForDay(uid, today).listen((logs) {
      _todayFoodLogs = logs;
      _syncDailySummary();
      _checkLoadingDone();
    }, onError: (e) {
      debugPrint('Error listening to food logs: $e');
      _hasError = true;
      _errorMessage = 'Failed to load daily food logs. Please try again.';
      _checkLoadingDone();
    });

    // 3. Listen to today's water logs
    _waterSubscription = _waterRepository.getWaterLogsForDay(uid, today).listen((logs) {
      _todayWaterLogs = logs;
      _syncDailySummary();
      _checkLoadingDone();
    }, onError: (e) {
      debugPrint('Error listening to water logs: $e');
      _hasError = true;
      _errorMessage = 'Failed to load daily hydration logs. Please try again.';
      _checkLoadingDone();
    });

    // 4. Listen to today's exercise logs
    _exerciseSubscription = _exerciseRepository.getExerciseLogsForDay(uid, today).listen((logs) {
      _todayExerciseLogs = logs;
      _syncDailySummary();
      _checkLoadingDone();
    }, onError: (e) {
      debugPrint('Error listening to exercise logs: $e');
      _hasError = true;
      _errorMessage = 'Failed to load daily workout logs. Please try again.';
      _checkLoadingDone();
    });
  }

  void _checkLoadingDone() {
    if (_isLoading) {
      _isLoading = false;
    }
    notifyListeners();
  }

  void _cancelSubscriptions() {
    _userSubscription?.cancel();
    _foodSubscription?.cancel();
    _waterSubscription?.cancel();
    _exerciseSubscription?.cancel();
    _summarySubscription?.cancel();
  }

  String _formatDateKey(DateTime date) {
    final year = date.year;
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  Future<void> _syncDailySummary() async {
    final uid = _currentUid;
    if (uid == null) return;
    final dateStr = _formatDateKey(DateTime.now());

    final breakfastLogs = _todayFoodLogs.where((log) => log.mealType == 'Breakfast');
    final lunchLogs = _todayFoodLogs.where((log) => log.mealType == 'Lunch');
    final dinnerLogs = _todayFoodLogs.where((log) => log.mealType == 'Dinner');
    final snackLogs = _todayFoodLogs.where((log) => log.mealType == 'Snack' || log.mealType == 'Snacks');

    // 1. Breakfast totals
    final double bCal = breakfastLogs.fold(0.0, (acc, log) => acc + log.calories);
    final double bProtein = breakfastLogs.fold(0.0, (acc, log) => acc + log.protein);
    final double bCarbs = breakfastLogs.fold(0.0, (acc, log) => acc + log.carbs);
    final double bFat = breakfastLogs.fold(0.0, (acc, log) => acc + log.fat);
    final double bFiber = breakfastLogs.fold(0.0, (acc, log) => acc + log.fiber);

    // 2. Lunch totals
    final double lCal = lunchLogs.fold(0.0, (acc, log) => acc + log.calories);
    final double lProtein = lunchLogs.fold(0.0, (acc, log) => acc + log.protein);
    final double lCarbs = lunchLogs.fold(0.0, (acc, log) => acc + log.carbs);
    final double lFat = lunchLogs.fold(0.0, (acc, log) => acc + log.fat);
    final double lFiber = lunchLogs.fold(0.0, (acc, log) => acc + log.fiber);

    // 3. Dinner totals
    final double dCal = dinnerLogs.fold(0.0, (acc, log) => acc + log.calories);
    final double dProtein = dinnerLogs.fold(0.0, (acc, log) => acc + log.protein);
    final double dCarbs = dinnerLogs.fold(0.0, (acc, log) => acc + log.carbs);
    final double dFat = dinnerLogs.fold(0.0, (acc, log) => acc + log.fat);
    final double dFiber = dinnerLogs.fold(0.0, (acc, log) => acc + log.fiber);

    // 4. Snacks/Snack totals
    final double sCal = snackLogs.fold(0.0, (acc, log) => acc + log.calories);
    final double sProtein = snackLogs.fold(0.0, (acc, log) => acc + log.protein);
    final double sCarbs = snackLogs.fold(0.0, (acc, log) => acc + log.carbs);
    final double sFat = snackLogs.fold(0.0, (acc, log) => acc + log.fat);
    final double sFiber = snackLogs.fold(0.0, (acc, log) => acc + log.fiber);

    // Explicit Daily Totals calculations
    final double caloriesConsumedVal = bCal + lCal + dCal + sCal;
    final double proteinVal = bProtein + lProtein + dProtein + sProtein;
    final double carbsVal = bCarbs + lCarbs + dCarbs + sCarbs;
    final double fatVal = bFat + lFat + dFat + sFat;
    final double fiberVal = bFiber + lFiber + dFiber + sFiber;

    final int waterVal = _todayWaterLogs.fold(0, (total, item) => total + item.amountMl);
    final double caloriesBurnedVal = _todayExerciseLogs.fold(0.0, (total, item) => total + item.caloriesBurned);
    final int workoutMinutesVal = _todayExerciseLogs.fold(0, (total, item) => total + item.durationMinutes);

    final summaryData = {
      'caloriesConsumed': caloriesConsumedVal,
      'caloriesGoal': targetCalories,
      'protein': proteinVal,
      'carbs': carbsVal,
      'fat': fatVal,
      'fiber': fiberVal,
      'water': waterVal,
      'waterGoal': targetWater,
      'waterConsumed': waterVal,
      'remainingWater': (targetWater - waterVal).clamp(0, targetWater),
      'completionPercentage': targetWater > 0 ? (waterVal / targetWater * 100) : 0.0,
      'caloriesBurned': caloriesBurnedVal,
      'workoutMinutes': workoutMinutesVal,
      'workoutDuration': workoutMinutesVal,
      'workoutCount': _todayExerciseLogs.length,
      'breakfastCount': breakfastLogs.length,
      'lunchCount': lunchLogs.length,
      'dinnerCount': dinnerLogs.length,
      'snackCount': snackLogs.length,
      // Detailed meal breakdowns inside summary document
      'breakfastCalories': bCal,
      'breakfastProtein': bProtein,
      'breakfastCarbs': bCarbs,
      'breakfastFat': bFat,
      'breakfastFiber': bFiber,
      'lunchCalories': lCal,
      'lunchProtein': lProtein,
      'lunchCarbs': lCarbs,
      'lunchFat': lFat,
      'lunchFiber': lFiber,
      'dinnerCalories': dCal,
      'dinnerProtein': dProtein,
      'dinnerCarbs': dCarbs,
      'dinnerFat': dFat,
      'dinnerFiber': dFiber,
      'snacksCalories': sCal,
      'snacksProtein': sProtein,
      'snacksCarbs': sCarbs,
      'snacksFat': sFat,
      'snacksFiber': sFiber,
      'updatedAt': FieldValue.serverTimestamp(),
    };

    final batch = FirebaseFirestore.instance.batch();

    // 1. Write to daily_summary/uid/days/yyyy-MM-dd
    final docRef1 = FirebaseFirestore.instance
        .collection('daily_summary')
        .doc(uid)
        .collection('days')
        .doc(dateStr);
    batch.set(docRef1, summaryData, SetOptions(merge: true));

    // 2. Write to daily_summary/uid/yyyy-MM-dd (Task 8 path)
    final docRef2 = FirebaseFirestore.instance
        .collection('daily_summary')
        .doc(uid)
        .collection(dateStr)
        .doc('summary');
    batch.set(docRef2, summaryData, SetOptions(merge: true));

    await batch.commit();

    // Update daily hydration streak in Firestore user profile
    await _updateHydrationStreak();
  }

  Future<void> _updateHydrationStreak() async {
    final uid = _currentUid;
    if (uid == null) return;

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('daily_summary')
          .doc(uid)
          .collection('days')
          .orderBy(FieldPath.documentId, descending: true)
          .limit(30)
          .get();

      final docs = snapshot.docs;
      final Map<String, bool> goalMetMap = {};
      for (final doc in docs) {
        final data = doc.data();
        final int water = data['water'] as int? ?? 0;
        final int target = data['waterGoal'] as int? ?? 2500;
        goalMetMap[doc.id] = water >= target;
      }

      int streak = 0;
      DateTime checkDate = DateTime.now();

      final todayKey = _formatDateKey(checkDate);
      if (goalMetMap[todayKey] == true) {
        streak++;
      }

      while (true) {
        checkDate = checkDate.subtract(const Duration(days: 1));
        final key = _formatDateKey(checkDate);

        if (goalMetMap.containsKey(key)) {
          if (goalMetMap[key] == true) {
            streak++;
          } else {
            break;
          }
        } else {
          break;
        }
      }

      final currentStreak = (streak == 0 && goalMetMap[todayKey] == true) ? 1 : streak;

      int bestStreak = _userProfile?['waterBestStreak'] as int? ?? 0;
      if (currentStreak > bestStreak) {
        bestStreak = currentStreak;
      }

      await FirebaseFirestore.instance.collection('users').doc(uid).update({
        'waterCurrentStreak': currentStreak,
        'waterBestStreak': bestStreak,
      });
    } catch (e) {
      debugPrint('Error updating hydration streak: $e');
    }
  }

  // Quick Action: Log Water
  Future<void> logWater(int amountMl) async {
    if (_currentUid == null) return;
    final log = WaterLog(
      id: '',
      amountMl: amountMl,
      timestamp: DateTime.now(),
    );
    await _waterRepository.addWaterLog(_currentUid!, log);
  }

  // Quick Action: Delete Water Log
  Future<void> deleteWaterLog(String logId) async {
    if (_currentUid == null) return;
    DateTime logDate = DateTime.now();
    try {
      final log = _todayWaterLogs.firstWhere((l) => l.id == logId);
      logDate = log.timestamp;
    } catch (_) {}
    await _waterRepository.deleteWaterLog(_currentUid!, logId, logDate);
  }

  // Quick Action: Update Water Log amount
  Future<void> updateWaterLog(String logId, int newAmount) async {
    if (_currentUid == null) return;
    DateTime logDate = DateTime.now();
    try {
      final log = _todayWaterLogs.firstWhere((l) => l.id == logId);
      logDate = log.timestamp;
    } catch (_) {}
    await _waterRepository.updateWaterLog(_currentUid!, logId, logDate, newAmount);
  }

  // Quick Action: Log Food
  Future<void> logFood(FoodLog log) async {
    if (_currentUid == null) return;

    // 1. Instant optimistic local update for zero latency dashboard update
    _todayFoodLogs.insert(0, log);
    await _syncDailySummary();
    notifyListeners();

    // 2. Sync to Firestore backend
    await _foodRepository.addFoodLog(_currentUid!, log);
  }

  /// 1-Tap Action: Log an entire MealTemplate to daily food logs
  Future<void> logMealTemplate(MealTemplate template, {String? targetMealType}) async {
    if (_currentUid == null) return;
    final mealType = targetMealType ?? template.category;

    for (final item in template.items) {
      final log = FoodLog(
        id: '',
        name: item.name,
        foodId: item.foodId,
        servingSize: item.servingSize,
        quantity: item.quantity,
        calories: item.calories,
        protein: item.protein,
        carbs: item.carbs,
        fat: item.fat,
        fiber: item.fiber,
        mealType: mealType == 'Snacks' ? 'Snack' : mealType,
        timestamp: DateTime.now(),
        imageUrl: '',
      );
      await logFood(log);
    }
  }

  // Quick Action: Delete Food Log
  Future<void> deleteFoodLog(String logId) async {
    if (_currentUid == null) return;

    // 1. Instant local update
    _todayFoodLogs.removeWhere((item) => item.id == logId);
    await _syncDailySummary();
    notifyListeners();

    // 2. Delete from Firestore backend
    await _foodRepository.deleteFoodLog(_currentUid!, logId);
  }

  // Favorites Enhancement Actions (Task 9)
  Stream<List<FavoriteItem>> get favoriteItemsStream {
    if (_currentUid == null) return const Stream.empty();
    return _foodRepository.getFavoriteItemsStream(_currentUid!);
  }

  Future<void> togglePinFavorite(String foodId, bool isPinned) async {
    if (_currentUid == null) return;
    await _foodRepository.togglePinFavorite(_currentUid!, foodId, isPinned);
  }

  Future<void> updateFavoriteCategory(String foodId, String categoryTag) async {
    if (_currentUid == null) return;
    await _foodRepository.updateFavoriteCategory(_currentUid!, foodId, categoryTag);
  }

  Future<void> removeFavoriteFood(String foodId) async {
    if (_currentUid == null) return;
    await _foodRepository.removeFavoriteFood(_currentUid!, foodId);
  }

  // --- SCANNER HISTORY ACTIONS (Task 10 & 16: Lazy Loading & Caching) ---
  Stream<List<ScanHistoryItem>> getScanHistoryStream({int limit = 15}) {
    if (_currentUid == null) return const Stream.empty();
    return _foodRepository.getScanHistoryStream(_currentUid!, limit: limit);
  }

  Stream<List<ScanHistoryItem>> get scanHistoryStream => getScanHistoryStream(limit: 15);

  Future<void> addScanHistory(ScanHistoryItem item) async {
    if (_currentUid == null) return;
    await _foodRepository.addScanHistory(_currentUid!, item);
  }

  Future<void> deleteScanHistoryItem(String historyId) async {
    if (_currentUid == null) return;
    await _foodRepository.deleteScanHistoryItem(_currentUid!, historyId);
  }

  Future<void> clearAllScanHistory() async {
    if (_currentUid == null) return;
    await _foodRepository.clearAllScanHistory(_currentUid!);
  }

  // --- SCANNER SETTINGS ACTIONS (Task 13: scanner_settings/{uid}) ---
  Stream<ScannerSettings> get scannerSettingsStream {
    if (_currentUid == null) return Stream.value(ScannerSettings());
    return _foodRepository.getScannerSettingsStream(_currentUid!);
  }

  Future<void> updateScannerSettings(ScannerSettings settings) async {
    if (_currentUid == null) return;
    await _foodRepository.updateScannerSettings(_currentUid!, settings);
  }

  // --- MEAL TEMPLATES ACTIONS (Task 13: meal_templates/{uid}/templates) ---
  final MealTemplateRepository _mealTemplateRepository = MealTemplateRepository();

  Stream<List<MealTemplate>> get mealTemplatesStream {
    if (_currentUid == null) return const Stream.empty();
    return _mealTemplateRepository.getMealTemplatesStream(_currentUid!);
  }

  Future<void> saveCustomMealTemplate(MealTemplate template) async {
    if (_currentUid == null) return;
    await _mealTemplateRepository.saveMealTemplate(_currentUid!, template);
  }

  Future<void> deleteMealTemplate(String templateId) async {
    if (_currentUid == null) return;
    await _mealTemplateRepository.deleteMealTemplate(_currentUid!, templateId);
  }

  // Quick Action: Log Exercise
  Future<void> logExercise(ExerciseLog log) async {
    if (_currentUid == null) return;
    await _exerciseRepository.addExerciseLog(_currentUid!, log);
  }

  // Quick Action: Delete Exercise Log
  Future<void> deleteExerciseLog(String logId) async {
    if (_currentUid == null) return;
    await _exerciseRepository.deleteExerciseLog(_currentUid!, logId);
  }

  // Generate Personalized Insights
  List<Map<String, dynamic>> getPersonalizedInsights() {
    final List<Map<String, dynamic>> insights = [];

    // 1. Water remaining rule
    final waterRemaining = targetWater - consumedWater;
    if (waterRemaining > 0) {
      insights.add({
        'type': 'hydration',
        'title': 'Stay Hydrated',
        'message': waterRemaining == 500
            ? 'Drink 500ml more water today.'
            : 'Drink ${waterRemaining}ml more water today.',
        'color': Colors.lightBlue,
        'icon': Icons.local_drink,
      });
    } else {
      insights.add({
        'type': 'hydration',
        'title': 'Hydration Perfect',
        'message': 'Great job meeting your hydration goal!',
        'color': Colors.teal,
        'icon': Icons.done_all,
      });
    }

    // 2. Protein rule
    if (consumedProtein < targetProtein * 0.6) {
      insights.add({
        'type': 'nutrition',
        'title': 'Protein Intake',
        'message': 'Increase your protein intake.',
        'color': Colors.orange,
        'icon': Icons.restaurant_menu,
      });
    }

    // 3. Calorie goal rule
    if (consumedCalories > 0 && remainingCalories.abs() <= 150) {
      insights.add({
        'type': 'nutrition',
        'title': 'Calories Goal Met',
        'message': 'Great job meeting your calorie goal!',
        'color': Colors.green,
        'icon': Icons.check_circle_outline,
      });
    }

    // 4. Exercise walk rule
    if (todayExerciseLogs.isEmpty) {
      insights.add({
        'type': 'activity',
        'title': 'Daily Activity',
        'message': 'Consider a light evening walk.',
        'color': Colors.purple,
        'icon': Icons.directions_walk,
      });
    }

    // Fallback/Default insight if list is empty
    if (insights.isEmpty) {
      insights.add({
        'type': 'general',
        'title': 'Track your Progress',
        'message': 'Log your food, water, and workouts to get personalized AI suggestions.',
        'color': Colors.purple,
        'icon': Icons.lightbulb_outline,
      });
    }

    return insights;
  }

  @override
  void dispose() {
    _cancelSubscriptions();
    super.dispose();
  }
}

final DashboardController dashboardController = DashboardController();
