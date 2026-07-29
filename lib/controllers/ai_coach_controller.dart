import 'package:flutter/material.dart';
import '../controllers/dashboard_controller.dart';
import '../controllers/auth_controller.dart';
import '../models/ai_user_context.dart';
import '../models/ai_chat_thread.dart';
import '../repositories/ai_chat_repository.dart';
import '../services/ai/user_context_builder_service.dart';
import '../services/ai/ai_nutrition_analysis_engine.dart';
import '../services/ai/ai_smart_recommendation_engine.dart';
import '../services/ai/ai_meal_planner_service.dart';

class AICoachController extends ChangeNotifier {
  final UserContextBuilderService _contextBuilder = UserContextBuilderService();
  final AIChatRepository _chatRepository = AIChatRepository();
  final AIMealPlannerService _mealPlannerService = AIMealPlannerService();

  String _activeQuery = '';
  bool _isLoading = true;

  AIUserContext? _userContext;
  NutritionHealthReport? _nutritionReport;
  List<SmartRecommendationItem> _recommendations = [];
  List<GeneratedMealSlot> _todayMealSlots = [];
  List<AIChatThread> _chatHistory = [];

  bool get isLoading => _isLoading;
  String get activeQuery => _activeQuery;
  AIUserContext? get userContext => _userContext;
  NutritionHealthReport? get nutritionReport => _nutritionReport;
  List<SmartRecommendationItem> get recommendations => _recommendations;
  List<GeneratedMealSlot> get todayMealSlots => _todayMealSlots;
  List<AIChatThread> get chatHistory => _chatHistory;

  // Dynamic getters straight from dashboardController
  String get userName => dashboardController.userName;
  String get userGoal => dashboardController.userGoal;
  double get consumedCalories => dashboardController.consumedCalories;
  double get targetCalories => dashboardController.targetCalories;
  double get consumedProtein => dashboardController.consumedProtein;
  double get consumedCarbs => dashboardController.consumedCarbs;
  double get consumedFat => dashboardController.consumedFat;
  int get consumedWater => dashboardController.consumedWater;
  int get targetWater => dashboardController.targetWater;

  // Dynamic quick questions tailored to user state
  List<String> get quickQuestions {
    final questions = <String>[];
    if (consumedCalories < targetCalories * 0.5) {
      questions.add('What should I eat to reach my calorie goal today?');
    } else {
      questions.add('Am I reaching my daily protein goal?');
    }
    if (consumedWater < targetWater * 0.7) {
      questions.add('Why is hydration important and how much do I need?');
    } else {
      questions.add('Is my hydration level optimal?');
    }
    questions.add('Healthy low-carb snack options for $userGoal?');
    questions.add('How to balance my macros for $userGoal?');
    questions.add('Best post-workout meal for muscle recovery?');
    return questions;
  }

  AICoachController() {
    _initialize();
    dashboardController.addListener(_onDashboardUpdated);
  }

  Future<void> _initialize() async {
    _isLoading = true;
    notifyListeners();
    await _refreshAll();
  }

  void _onDashboardUpdated() {
    _refreshAll();
  }

  Future<void> _refreshAll() async {
    try {
      // Build context from real user data + dashboardController
      _userContext = await _contextBuilder.buildContext(
        dashboardController: dashboardController,
        forceRefresh: true,
      );

      // Nutrition analysis from real logs
      final ctx = _userContext!;
      _nutritionReport = AINutritionAnalysisEngine.analyzeTodayNutrition(
        userContext: ctx,
        todayLogs: dashboardController.todayFoodLogs,
      );

      // Smart recommendations from real context
      _recommendations = AISmartRecommendationEngine.generateRecommendations(ctx);

      // Load meal plan (if already generated today, reuse)
      if (_todayMealSlots.isEmpty) {
        final plan = await _mealPlannerService.generateMealPlan(ctx);
        _todayMealSlots = plan.slots;
      }

      // Load real chat history from Firestore
      final uid = authController.user?.uid;
      if (uid != null) {
        _chatRepository.getChatThreadsStream(uid, limit: 5).listen((threads) {
          _chatHistory = threads;
          notifyListeners();
        });
      }

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      debugPrint('AICoachController error: $e');
      _isLoading = false;
      notifyListeners();
    }
  }

  void setActiveQuery(String query) {
    _activeQuery = query;
    notifyListeners();
  }

  @override
  void dispose() {
    dashboardController.removeListener(_onDashboardUpdated);
    super.dispose();
  }
}
