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
  static const String aiChat = '/ai-chat';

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
    ],
  );
}

