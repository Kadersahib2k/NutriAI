import 'package:go_router/go_router.dart';
import 'package:nutri_ai/controllers/auth_controller.dart';
import '../../views/splash/splash_page.dart';
import '../../views/onboarding/onboarding_page.dart';
import '../../views/auth/login_page.dart';
import '../../views/auth/register_page.dart';
import '../../views/auth/verify_email_page.dart';
import '../../views/auth/forgot_password_page.dart';
import '../../views/profile/complete_profile_page.dart';
import '../../views/home/home_page.dart';
import '../../views/food/food_page.dart';
import '../../views/food/scan_food_page.dart';
import '../../views/water/water_page.dart';
import '../../views/exercise/exercise_page.dart';
import '../../views/progress/progress_page.dart';
import '../../views/settings/settings_page.dart';
import '../../views/ai_chat/ai_chat_page.dart';
import '../../views/ai_chat/ai_chat_conversation_page.dart';

import '../../views/ai_chat/ai_meal_planner_page.dart';

import '../../views/ai_chat/ai_nutrition_analysis_page.dart';

import '../../views/ai_chat/ai_healthy_swaps_page.dart';

import '../../views/ai_chat/ai_weekly_summary_page.dart';

import '../../views/ai_chat/ai_chat_history_page.dart';

import '../../views/settings/ai_settings_page.dart';
import '../../views/reminders/reminder_center_page.dart';
import '../../views/reminders/meal_reminders_page.dart';
import '../../views/reminders/water_reminders_page.dart';
import '../../views/reminders/workout_reminders_page.dart';
import '../../views/reminders/weight_reminders_page.dart';
import '../../views/reminders/ai_tip_reminders_page.dart';
import '../../views/habits/habit_tracker_page.dart';
import '../../views/habits/habit_streak_page.dart';
import '../../views/habits/daily_habit_score_page.dart';
import '../../views/habits/habit_calendar_page.dart';
import '../../views/reminders/notification_history_page.dart';
import '../../views/reminders/reminder_settings_page.dart';

class AppRoutes {
  AppRoutes._();

  // Route path constants
  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String login = '/login';
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';
  static const String verifyEmail = '/verify-email';
  static const String completeProfile = '/complete-profile';
  static const String home = '/home';
  static const String food = '/food';
  static const String scanFood = '/scan-food';
  static const String water = '/water';
  static const String exercise = '/exercise';
  static const String progress = '/progress';
  static const String settings = '/settings';
  static const String reminders = '/reminders';
  static const String reminderSettings = '/reminders/settings';
  static const String notificationHistory = '/reminders/history';
  static const String habits = '/habits';
  static const String habitStreaks = '/habits/streaks';
  static const String dailyHabitScore = '/habits/score';
  static const String habitCalendar = '/habits/calendar';
  static const String mealReminders = '/reminders/meals';
  static const String waterReminders = '/reminders/water';
  static const String workoutReminders = '/reminders/workout';
  static const String weightReminders = '/reminders/weight';
  static const String aiTipReminders = '/reminders/ai-tips';
  static const String aiChat = '/ai-chat';
  static const String aiChatConversation = '/ai-chat-conversation';
  static const String aiMealPlanner = '/ai-meal-planner';
  static const String aiNutritionAnalysis = '/ai-nutrition-analysis';
  static const String aiHealthySwaps = '/ai-healthy-swaps';
  static const String aiWeeklySummary = '/ai-weekly-summary';
  static const String aiChatHistory = '/ai-chat-history';
  static const String aiSettings = '/ai-settings';

  // GoRouter routing mapping
  static final GoRouter router = GoRouter(
    initialLocation: splash,
    refreshListenable: authController,
    redirect: (context, state) {
      // If authController is not initialized, let Splash screen handle initialization
      if (!authController.isInitialized) {
        return null;
      }

      // If authController is currently loading, suspend redirects to allow tasks to finish
      if (authController.isLoading) {
        return null;
      }

      final bool isOnboarding = state.matchedLocation == onboarding;
      final bool isLogin = state.matchedLocation == login;
      final bool isRegister = state.matchedLocation == register;
      final bool isForgotPassword = state.matchedLocation == forgotPassword;
      final bool isVerifyEmail = state.matchedLocation == verifyEmail;
      final bool isCompleteProfile = state.matchedLocation == completeProfile;
      final bool isAuthRoute = isLogin || isRegister || isForgotPassword;

      // 1. Check Onboarding Completion
      if (!authController.onboardingCompleted) {
        if (!isOnboarding) return onboarding;
        return null;
      }

      // 2. Check Authentication State
      if (!authController.isAuthenticated) {
        if (!isAuthRoute) return login;
        return null;
      }

      // 3. Check Email Verification Status
      if (!authController.isEmailVerified) {
        if (!isVerifyEmail) return verifyEmail;
        return null;
      }

      // 4. Check Profile Completion Status
      if (!authController.isProfileCompleted) {
        if (!isCompleteProfile) return completeProfile;
        return null;
      }

      // 5. Already Fully Logged In & Set Up
      // Redirect to home if on splash, onboarding, auth, verification, or profile screen
      if (isOnboarding || isAuthRoute || isVerifyEmail || isCompleteProfile || state.matchedLocation == splash) {
        return home;
      }

      // No redirect needed for standard pages
      return null;
    },
    routes: [
      GoRoute(
        path: splash,
        builder: (context, state) => const SplashPage(),
      ),
      GoRoute(
        path: onboarding,
        builder: (context, state) => const OnboardingPage(),
      ),
      GoRoute(
        path: login,
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: register,
        builder: (context, state) => const RegisterPage(),
      ),
      GoRoute(
        path: forgotPassword,
        builder: (context, state) => const ForgotPasswordPage(),
      ),
      GoRoute(
        path: verifyEmail,
        builder: (context, state) => const VerifyEmailPage(),
      ),
      GoRoute(
        path: completeProfile,
        builder: (context, state) => const CompleteProfilePage(),
      ),
      GoRoute(
        path: home,
        builder: (context, state) => const HomePage(),
      ),
      GoRoute(
        path: food,
        builder: (context, state) {
          final defaultMealType = state.uri.queryParameters['mealType'];
          return FoodPage(defaultMealType: defaultMealType);
        },
      ),
      GoRoute(
        path: scanFood,
        builder: (context, state) => const ScanFoodPage(),
      ),
      GoRoute(
        path: water,
        builder: (context, state) => const WaterPage(),
      ),
      GoRoute(
        path: exercise,
        builder: (context, state) => const ExercisePage(),
      ),
      GoRoute(
        path: progress,
        builder: (context, state) => const ProgressPage(),
      ),
      GoRoute(
        path: settings,
        builder: (context, state) => const SettingsPage(),
      ),
      GoRoute(
        path: aiChat,
        builder: (context, state) => const AIChatPage(),
      ),
      GoRoute(
        path: aiChatConversation,
        builder: (context, state) {
          final prompt = state.uri.queryParameters['prompt'];
          return AIChatConversationPage(initialPrompt: prompt);
        },
      ),
      GoRoute(
        path: aiMealPlanner,
        builder: (context, state) => const AIMealPlannerPage(),
      ),
      GoRoute(
        path: aiNutritionAnalysis,
        builder: (context, state) => const AINutritionAnalysisPage(),
      ),
      GoRoute(
        path: aiHealthySwaps,
        builder: (context, state) => const AIHealthySwapsPage(),
      ),
      GoRoute(
        path: aiWeeklySummary,
        builder: (context, state) => const AIWeeklySummaryPage(),
      ),
      GoRoute(
        path: aiChatHistory,
        builder: (context, state) => const AIChatHistoryPage(),
      ),
      GoRoute(
        path: aiSettings,
        builder: (context, state) => const AISettingsPage(),
      ),
      GoRoute(
        path: reminders,
        builder: (context, state) => const ReminderCenterPage(),
      ),
      GoRoute(
        path: reminderSettings,
        builder: (context, state) => const ReminderSettingsPage(),
      ),
      GoRoute(
        path: notificationHistory,
        builder: (context, state) => const NotificationHistoryPage(),
      ),
      GoRoute(
        path: habits,
        builder: (context, state) => const HabitTrackerPage(),
      ),
      GoRoute(
        path: habitStreaks,
        builder: (context, state) => const HabitStreakPage(),
      ),
      GoRoute(
        path: dailyHabitScore,
        builder: (context, state) => const DailyHabitScorePage(),
      ),
      GoRoute(
        path: habitCalendar,
        builder: (context, state) => const HabitCalendarPage(),
      ),
      GoRoute(
        path: mealReminders,
        builder: (context, state) => const MealRemindersPage(),
      ),
      GoRoute(
        path: waterReminders,
        builder: (context, state) => const WaterRemindersPage(),
      ),
      GoRoute(
        path: workoutReminders,
        builder: (context, state) => const WorkoutRemindersPage(),
      ),
      GoRoute(
        path: weightReminders,
        builder: (context, state) => const WeightRemindersPage(),
      ),
      GoRoute(
        path: aiTipReminders,
        builder: (context, state) => const AITipRemindersPage(),
      ),
    ],
  );
}


