import 'package:flutter/foundation.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/dashboard_controller.dart';
import '../../models/ai_user_context.dart';
import '../../repositories/user_repository.dart';

class UserContextBuilderService {
  final UserRepository _userRepository = UserRepository();

  AIUserContext? _cachedContext;
  DateTime? _lastFetchTime;
  final Duration _cacheTtl = const Duration(seconds: 60);

  /// Automatically aggregates profile data & daily metrics into an AIUserContext
  Future<AIUserContext> buildContext({
    String? uid,
    DashboardController? dashboardController,
    bool forceRefresh = false,
  }) async {
    // Reuse cached context if built within 60 seconds and not forced
    if (!forceRefresh && _cachedContext != null && _lastFetchTime != null) {
      if (DateTime.now().difference(_lastFetchTime!) < _cacheTtl) {
        return _cachedContext!;
      }
    }

    try {
      final targetUid = uid ?? authController.user?.uid;
      
      Map<String, dynamic>? profileData;
      if (targetUid != null) {
        profileData = await _userRepository.getUserProfile(targetUid);
      }

      final age = profileData?['age'] as int? ?? 28;
      final gender = profileData?['gender'] as String? ?? 'Male';
      final height = (profileData?['height'] as num?)?.toDouble() ?? 175.0;
      final weight = (profileData?['weight'] as num?)?.toDouble() ?? 72.0;
      final goal = profileData?['goal'] as String? ?? 'Weight Loss';
      final activityLevel = profileData?['activityLevel'] as String? ?? 'Moderately Active';
      
      List<String> allergies = [];
      if (profileData?['allergies'] is List) {
        allergies = List<String>.from(profileData!['allergies']);
      } else if (profileData?['allergies'] is String && profileData!['allergies'].toString().isNotEmpty) {
        allergies = [profileData['allergies'].toString()];
      }

      List<String> foodPreferences = [];
      if (profileData?['foodPreference'] is List) {
        foodPreferences = List<String>.from(profileData!['foodPreference']);
      } else if (profileData?['foodPreference'] is String && profileData!['foodPreference'].toString().isNotEmpty) {
        foodPreferences = [profileData['foodPreference'].toString()];
      }

      // Extract 100% dynamic metrics from dashboardController if active
      final ctrl = dashboardController ?? (authController.user?.uid != null ? dashboardController : null);
      
      double caloriesConsumed = ctrl?.consumedCalories ?? 0.0;
      double targetCalories = ctrl?.targetCalories ?? ((profileData?['targetCalories'] as num?)?.toDouble() ?? 2000.0);
      int waterIntakeMl = ctrl?.consumedWater ?? 0;
      int targetWaterMl = ctrl?.targetWater ?? ((profileData?['targetWater'] as num?)?.toInt() ?? 2500);

      String workoutSummary = 'No workouts logged today yet';
      if (ctrl != null && ctrl.todayExerciseLogs.isNotEmpty) {
        final totalMins = ctrl.todayExerciseLogs.fold(0, (acc, l) => acc + l.durationMinutes);
        final totalBurned = ctrl.burnedCalories.round();
        workoutSummary = '$totalMins mins Active Workout ($totalBurned kcal burned)';
      }

      List<String> recentMeals = [];
      if (ctrl != null && ctrl.todayFoodLogs.isNotEmpty) {
        recentMeals = ctrl.todayFoodLogs.take(3).map((f) => '${f.name} (${f.calories.round()} kcal)').toList();
      } else {
        recentMeals = ['No meals logged today yet'];
      }

      final contextResult = AIUserContext(
        age: age,
        gender: gender,
        height: height,
        weight: weight,
        goal: goal,
        activityLevel: activityLevel,
        caloriesConsumedToday: caloriesConsumed,
        targetCalories: targetCalories,
        waterIntakeMl: waterIntakeMl,
        targetWaterMl: targetWaterMl,
        workoutSummary: workoutSummary,
        recentMeals: recentMeals,
        allergies: allergies.isEmpty ? ['None'] : allergies,
        foodPreferences: foodPreferences.isEmpty ? ['High Protein'] : foodPreferences,
      );

      _cachedContext = contextResult;
      _lastFetchTime = DateTime.now();
      return contextResult;
    } catch (e) {
      debugPrint('UserContextBuilderService error: $e');
      return AIUserContext.defaultContext();
    }
  }

  /// Builds prompt enriched with user system context
  Future<String> buildEnrichedPrompt(String userQuery, {String? uid, DashboardController? dashboardController}) async {
    final contextObj = await buildContext(uid: uid, dashboardController: dashboardController);
    final systemPayload = contextObj.toSystemPrompt();
    return '$systemPayload\n[USER QUERY]\n$userQuery';
  }
}
