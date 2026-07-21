import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:nutri_ai/app/theme/app_colors.dart';
import 'package:nutri_ai/app/theme/app_text_styles.dart';
import 'package:nutri_ai/controllers/auth_controller.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> with TickerProviderStateMixin {
  late AnimationController _logoAnimationController;
  late Animation<double> _logoScale;
  late Animation<double> _logoOpacity;

  String _loadingStatus = "Starting app...";
  bool _hasError = false;
  String _errorMessage = "";

  // Progress steps for premium visual experience
  bool _connectivityPassed = false;
  bool _firebasePassed = false;
  bool _authInitPassed = false;

  @override
  void initState() {
    super.initState();

    // Initial Logo Animation Controller (Scale + Fade)
    _logoAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    _logoScale = CurvedAnimation(
      parent: _logoAnimationController,
      curve: Curves.elasticOut,
    );

    _logoOpacity = CurvedAnimation(
      parent: _logoAnimationController,
      curve: const Interval(0.0, 0.6, curve: Curves.easeIn),
    );

    _logoAnimationController.forward();

    // Start checking system state
    _runInitializationChecks();
  }

  @override
  void dispose() {
    _logoAnimationController.dispose();
    super.dispose();
  }

  Future<void> _runInitializationChecks() async {
    setState(() {
      _hasError = false;
      _errorMessage = "";
      _loadingStatus = "Verifying internet connection...";
    });

    try {
      // 1. Check Internet Connectivity
      bool hasConnection = await _checkConnectivity();
      if (!hasConnection) {
        throw const SocketException("No internet access detected. Please check your connection.");
      }
      setState(() {
        _connectivityPassed = true;
        _loadingStatus = "Connecting to services...";
      });
      await Future.delayed(const Duration(milliseconds: 400)); // Smooth transitions

      // 2. Check Firebase Initialization
      bool isFirebaseInit = await _checkFirebase();
      if (!isFirebaseInit) {
        throw Exception("Failed to initialize remote services.");
      }
      setState(() {
        _firebasePassed = true;
        _loadingStatus = "Loading user session...";
      });
      await Future.delayed(const Duration(milliseconds: 400));

      // 3. Initialize Auth Controller
      await authController.initialize();
      setState(() {
        _authInitPassed = true;
        _loadingStatus = "Welcome to NutriAI!";
      });
      
    } catch (e) {
      setState(() {
        _hasError = true;
        _errorMessage = e.toString().replaceFirst("Exception: ", "").replaceFirst("SocketException: ", "");
      });
    }
  }

  Future<bool> _checkConnectivity() async {
    try {
      final result = await InternetAddress.lookup('google.com')
          .timeout(const Duration(seconds: 5));
      return result.isNotEmpty && result[0].rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Future<bool> _checkFirebase() async {
    try {
      if (Firebase.apps.isEmpty) {
        // Fallback initialization just in case
        await Firebase.initializeApp();
      }
      return Firebase.apps.isNotEmpty;
    } catch (e) {
      debugPrint("Firebase init error: $e");
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final backgroundColor = isDarkMode ? AppColors.backgroundDark : AppColors.backgroundLight;
    final primaryTextColor = isDarkMode ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    final secondaryTextColor = isDarkMode ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;

    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: Stack(
          children: [
            // Middle Content: Animated Logo + Title
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Animated glowing leaf/heart logo
                  ScaleTransition(
                    scale: _logoScale,
                    child: FadeTransition(
                      opacity: _logoOpacity,
                      child: Container(
                        width: 110,
                        height: 110,
                        decoration: BoxDecoration(
                          color: AppColors.primary.withAlpha(isDarkMode ? 30 : 20),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.primary.withAlpha(80),
                            width: 2.0,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withAlpha(isDarkMode ? 40 : 20),
                              blurRadius: 24,
                              spreadRadius: 4,
                            )
                          ],
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.spa_rounded, // Premium health/lifestyle leaf icon
                            size: 54,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  
                  // NutriAI Title
                  Text(
                    "NutriAI",
                    style: AppTextStyles.displaySmall.copyWith(
                      color: primaryTextColor,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  
                  // Subtitle
                  Text(
                    "AI-Powered Nutrition & Wellness",
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: secondaryTextColor,
                      letterSpacing: 0.2,
                    ),
                  ),
                  
                  const SizedBox(height: 48),

                  // Status Checker UI
                  if (!_hasError) ...[
                    // Circular progress
                    const SizedBox(
                      width: 28,
                      height: 28,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                      ),
                    ),
                    const SizedBox(height: 20),
                    
                    // Animated loading text
                    Text(
                      _loadingStatus,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: secondaryTextColor,
                      ),
                    ),
                  ] else ...[
                    // Elegant error dialog card
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 32),
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: isDarkMode ? AppColors.cardDark : AppColors.cardLight,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: AppColors.error.withAlpha(60),
                        ),
                        boxShadow: isDarkMode ? AppColors.shadowDark : AppColors.shadowLight,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.wifi_off_rounded,
                            color: AppColors.error,
                            size: 40,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            "Initialization Failed",
                            style: AppTextStyles.titleMedium.copyWith(
                              color: primaryTextColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _errorMessage,
                            textAlign: TextAlign.center,
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: secondaryTextColor,
                            ),
                          ),
                          const SizedBox(height: 20),
                          
                          // Retry Button
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: _runInitializationChecks,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                elevation: 0,
                              ),
                              icon: const Icon(Icons.refresh_rounded, size: 20),
                              label: const Text(
                                "Retry",
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            
            // Bottom status indicators
            if (!_hasError)
              Positioned(
                bottom: 32,
                left: 0,
                right: 0,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildCheckDot("Net", _connectivityPassed),
                    _buildDivider(),
                    _buildCheckDot("Cloud", _firebasePassed),
                    _buildDivider(),
                    _buildCheckDot("Auth", _authInitPassed),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCheckDot(String label, bool passed) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final labelColor = isDarkMode ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          width: 18,
          height: 18,
          decoration: BoxDecoration(
            color: passed ? AppColors.primary : Colors.transparent,
            shape: BoxShape.circle,
            border: Border.all(
              color: passed ? AppColors.primary : (isDarkMode ? AppColors.borderDark : AppColors.borderLight),
              width: 1.5,
            ),
          ),
          child: Center(
            child: Icon(
              Icons.check_rounded,
              size: 11,
              color: passed ? Colors.white : Colors.transparent,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: AppTextStyles.labelSmall.copyWith(
            color: labelColor,
            fontSize: 10,
          ),
        ),
      ],
    );
  }

  Widget _buildDivider() {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: 32,
      height: 1,
      margin: const EdgeInsets.only(bottom: 16, left: 4, right: 4),
      color: isDarkMode ? AppColors.borderDark : AppColors.borderLight,
    );
  }
}
