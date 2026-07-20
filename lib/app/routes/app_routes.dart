import 'package:go_router/go_router.dart';
import '../../views/splash/splash_page.dart';
import '../../views/onboarding/onboarding_page.dart';
import '../../views/auth/login_page.dart';
import '../../views/auth/register_page.dart';
import '../../views/profile/complete_profile_page.dart';
import '../../views/home/home_page.dart';
import '../../views/food/food_page.dart';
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
  static const String completeProfile = '/complete-profile';
  static const String home = '/home';
  static const String food = '/food';
  static const String water = '/water';
  static const String exercise = '/exercise';
  static const String progress = '/progress';
  static const String settings = '/settings';
  static const String aiChat = '/ai-chat';

  // GoRouter routing mapping
  static final GoRouter router = GoRouter(
    initialLocation: splash,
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
        path: completeProfile,
        builder: (context, state) => const CompleteProfilePage(),
      ),
      GoRoute(
        path: home,
        builder: (context, state) => const HomePage(),
      ),
      GoRoute(
        path: food,
        builder: (context, state) => const FoodPage(),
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
