import 'package:flutter/material.dart';
import 'package:nutri_ai/app/theme/app_colors.dart';
import 'package:nutri_ai/app/theme/app_text_styles.dart';
import 'package:nutri_ai/controllers/auth_controller.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  // Onboarding data list
  final List<OnboardingData> _onboardingData = [
    OnboardingData(
      title: "Welcome to NutriAI",
      description: "Healthy living made simple. Experience the future of wellness tracking and guidance.",
      icon: Icons.spa_rounded,
      color: AppColors.primary,
      accentColor: AppColors.primaryContainer,
    ),
    OnboardingData(
      title: "Track Everything",
      description: "Log your daily calories, water intake, active workouts, and nutritious meals in seconds.",
      icon: Icons.insights_rounded,
      color: AppColors.secondary,
      accentColor: AppColors.secondaryContainer,
    ),
    OnboardingData(
      title: "AI-Powered Guidance",
      description: "Get personalized, scientifically-backed nutrition coaching and meal insights powered by Gemini.",
      icon: Icons.auto_awesome_rounded,
      color: AppColors.blue,
      accentColor: const Color(0xFFE0F2FE),
    ),
  ];

  void _onNextPressed() {
    if (_currentPage < _onboardingData.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOutCubic,
      );
    } else {
      _finishOnboarding();
    }
  }

  void _finishOnboarding() async {
    // Triggers local state change in AuthController and handles automatic router redirection
    await authController.completeOnboarding();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final backgroundColor = isDarkMode ? AppColors.backgroundDark : AppColors.backgroundLight;
    final primaryTextColor = isDarkMode ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;

    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            // Top Bar with Skip Button
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Logo/Branding
                  Row(
                    children: [
                      const Icon(Icons.spa_rounded, color: AppColors.primary, size: 24),
                      const SizedBox(width: 8),
                      Text(
                        "NutriAI",
                        style: AppTextStyles.titleMedium.copyWith(
                          color: primaryTextColor,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  
                  // Skip Button
                  AnimatedOpacity(
                    opacity: _currentPage == _onboardingData.length - 1 ? 0.0 : 1.0,
                    duration: const Duration(milliseconds: 300),
                    child: IgnorePointer(
                      ignoring: _currentPage == _onboardingData.length - 1,
                      child: TextButton(
                        onPressed: _finishOnboarding,
                        child: Text(
                          "Skip",
                          style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Page Slider
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                onPageChanged: (int page) {
                  setState(() {
                    _currentPage = page;
                  });
                },
                itemCount: _onboardingData.length,
                itemBuilder: (context, index) {
                  final data = _onboardingData[index];
                  return _buildPageContent(data, isDarkMode);
                },
              ),
            ),

            // Bottom Bar with Indicator & Controls
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Dots indicator
                  Row(
                    children: List.generate(
                      _onboardingData.length,
                      (index) => _buildIndicatorDot(index == _currentPage),
                    ),
                  ),

                  // Next/Get Started Action Button
                  ElevatedButton(
                    onPressed: _onNextPressed,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: EdgeInsets.symmetric(
                        horizontal: _currentPage == _onboardingData.length - 1 ? 24 : 32,
                        vertical: 16,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 0,
                    ),
                    child: AnimatedCrossFade(
                      firstChild: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Text(
                            "Next",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          SizedBox(width: 8),
                          Icon(Icons.arrow_forward_rounded, size: 18),
                        ],
                      ),
                      secondChild: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Text(
                            "Get Started",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          SizedBox(width: 8),
                          Icon(Icons.done_rounded, size: 18),
                        ],
                      ),
                      crossFadeState: _currentPage == _onboardingData.length - 1
                          ? CrossFadeState.showSecond
                          : CrossFadeState.showFirst,
                      duration: const Duration(milliseconds: 350),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPageContent(OnboardingData data, bool isDarkMode) {
    final primaryTextColor = isDarkMode ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    final secondaryTextColor = isDarkMode ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;

    return Padding(
      padding: const EdgeInsets.all(32.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Graphic Circle with Icon
          Container(
            width: 220,
            height: 220,
            decoration: BoxDecoration(
              color: data.accentColor.withAlpha(isDarkMode ? 30 : 50),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Container(
                width: 160,
                height: 160,
                decoration: BoxDecoration(
                  color: data.color.withAlpha(isDarkMode ? 50 : 25),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: data.color.withAlpha(90),
                    width: 2.0,
                  ),
                ),
                child: Center(
                  child: Icon(
                    data.icon,
                    size: 72,
                    color: data.color,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 48),

          // Title
          Text(
            data.title,
            textAlign: TextAlign.center,
            style: AppTextStyles.headlineLarge.copyWith(
              color: primaryTextColor,
              fontWeight: FontWeight.bold,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 16),

          // Description
          Text(
            data.description,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyLarge.copyWith(
              color: secondaryTextColor,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIndicatorDot(bool isActive) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.only(right: 8),
      height: 8,
      width: isActive ? 24 : 8,
      decoration: BoxDecoration(
        color: isActive ? AppColors.primary : AppColors.primary.withAlpha(50),
        borderRadius: BorderRadius.circular(4),
      ),
    );
  }
}

class OnboardingData {
  final String title;
  final String description;
  final IconData icon;
  final Color color;
  final Color accentColor;

  OnboardingData({
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
    required this.accentColor,
  });
}
