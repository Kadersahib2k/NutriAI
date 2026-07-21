import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:nutri_ai/app/theme/app_colors.dart';
import 'package:nutri_ai/app/theme/app_text_styles.dart';
import 'package:nutri_ai/app/theme/app_theme.dart';
import 'package:nutri_ai/controllers/auth_controller.dart';
import 'package:nutri_ai/utils/error_handler.dart';

class CompleteProfilePage extends StatefulWidget {
  const CompleteProfilePage({super.key});

  @override
  State<CompleteProfilePage> createState() => _CompleteProfilePageState();
}

class _CompleteProfilePageState extends State<CompleteProfilePage> {
  int _currentStep = 0;
  final PageController _pageController = PageController();
  final _step1FormKey = GlobalKey<FormState>();

  // Controllers
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _ageController = TextEditingController();
  final TextEditingController _heightController = TextEditingController();
  final TextEditingController _weightController = TextEditingController();
  final TextEditingController _allergiesController = TextEditingController();

  // Selection States
  String? _selectedGender;
  String? _selectedGoal;
  String? _selectedActivityLevel;
  String? _selectedFoodPreference;

  bool _localLoading = false;

  @override
  void initState() {
    super.initState();
    // Pre-fill Name if available from user details
    final user = authController.user;
    if (user != null) {
      if (user.displayName != null && user.displayName!.isNotEmpty) {
        _nameController.text = user.displayName!;
      } else if (user.email != null && user.email!.isNotEmpty) {
        final parts = user.email!.split('@');
        if (parts.isNotEmpty) {
          _nameController.text = parts[0];
        }
      }
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    _nameController.dispose();
    _ageController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    _allergiesController.dispose();
    super.dispose();
  }

  void _nextStep() {
    if (_currentStep == 0) {
      // Validate Step 1
      if (!_step1FormKey.currentState!.validate()) return;
      if (_selectedGender == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please select your gender'),
            backgroundColor: AppColors.error,
          ),
        );
        return;
      }
    } else if (_currentStep == 1) {
      // Validate Step 2
      if (_selectedGoal == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please select your fitness goal'),
            backgroundColor: AppColors.error,
          ),
        );
        return;
      }
      if (_selectedActivityLevel == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please select your activity level'),
            backgroundColor: AppColors.error,
          ),
        );
        return;
      }
    } else if (_currentStep == 2) {
      // Validate Step 3
      if (_selectedFoodPreference == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please select your food preference'),
            backgroundColor: AppColors.error,
          ),
        );
        return;
      }
      _submitProfile();
      return;
    }

    setState(() {
      _currentStep++;
      _pageController.animateToPage(
        _currentStep,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    });
  }

  void _previousStep() {
    if (_currentStep > 0) {
      setState(() {
        _currentStep--;
        _pageController.animateToPage(
          _currentStep,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
      });
    }
  }

  Future<void> _submitProfile() async {
    setState(() {
      _localLoading = true;
    });

    try {
      final profileData = {
        'name': _nameController.text.trim(),
        'age': int.parse(_ageController.text.trim()),
        'gender': _selectedGender,
        'height': double.parse(_heightController.text.trim()),
        'weight': double.parse(_weightController.text.trim()),
        'goal': _selectedGoal,
        'activityLevel': _selectedActivityLevel,
        'foodPreference': _selectedFoodPreference,
        'allergies': _allergiesController.text.trim().isNotEmpty
            ? _allergiesController.text.trim()
            : null,
      };

      await authController.completeProfileData(profileData);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile completed successfully!'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(ErrorHandler.getErrorMessage(e)),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _localLoading = false;
        });
      }
    }
  }

  // Input Validator helpers
  String? _validateRequired(String? value, String fieldName) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter your $fieldName';
    }
    return null;
  }

  String? _validateNumericRange(String? value, String fieldName, double min, double max) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter your $fieldName';
    }
    final numValue = double.tryParse(value);
    if (numValue == null || numValue < min || numValue > max) {
      return 'Please enter a valid $fieldName (${min.toInt()}-${max.toInt()})';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final backgroundColor = isDarkMode ? AppColors.backgroundDark : AppColors.backgroundLight;
    final primaryTextColor = isDarkMode ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    final isLoading = _localLoading || authController.isLoading;

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: Text(
          'Set Up Your Profile',
          style: AppTextStyles.titleLarge.copyWith(
            color: primaryTextColor,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SafeArea(
        child: isLoading
            ? const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(color: AppColors.primary),
                    SizedBox(height: 16),
                    Text(
                      'Saving your preferences...',
                      style: TextStyle(fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              )
            : Column(
                children: [
                  _buildStepIndicator(),
                  Expanded(
                    child: PageView(
                      controller: _pageController,
                      physics: const NeverScrollableScrollPhysics(),
                      children: [
                        _buildPersonalStep(),
                        _buildFitnessStep(),
                        _buildDietStep(),
                      ],
                    ),
                  ),
                  _buildBottomNavBar(),
                ],
              ),
      ),
    );
  }

  // --- Step UI Builders ---

  Widget _buildPersonalStep() {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final secondaryTextColor = isDarkMode ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Form(
        key: _step1FormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Tell us about yourself',
              style: AppTextStyles.headlineSmall.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              'We use this information to calculate your nutritional targets.',
              style: AppTextStyles.bodyMedium.copyWith(color: secondaryTextColor),
            ),
            const SizedBox(height: 24),
            _buildInputField(
              label: 'Full Name',
              hint: 'Your name',
              controller: _nameController,
              icon: Icons.person_rounded,
              validator: (v) => _validateRequired(v, 'name'),
            ),
            _buildInputField(
              label: 'Age',
              hint: 'e.g. 25',
              controller: _ageController,
              icon: Icons.calendar_today_rounded,
              keyboardType: TextInputType.number,
              suffixText: 'years',
              validator: (v) => _validateNumericRange(v, 'age', 1, 120),
            ),
            const SizedBox(height: 16),
            Text(
              'Gender',
              style: AppTextStyles.titleSmall.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                _buildCompactSelectionCard(
                  title: 'Male',
                  icon: Icons.male_rounded,
                  isSelected: _selectedGender == 'Male',
                  onTap: () => setState(() => _selectedGender = 'Male'),
                ),
                _buildCompactSelectionCard(
                  title: 'Female',
                  icon: Icons.female_rounded,
                  isSelected: _selectedGender == 'Female',
                  onTap: () => setState(() => _selectedGender = 'Female'),
                ),
                _buildCompactSelectionCard(
                  title: 'Other',
                  icon: Icons.transgender_rounded,
                  isSelected: _selectedGender == 'Other',
                  onTap: () => setState(() => _selectedGender = 'Other'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildInputField(
                    label: 'Height',
                    hint: 'e.g. 175',
                    controller: _heightController,
                    icon: Icons.height_rounded,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    suffixText: 'cm',
                    validator: (v) => _validateNumericRange(v, 'height', 50, 300),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildInputField(
                    label: 'Weight',
                    hint: 'e.g. 70',
                    controller: _weightController,
                    icon: Icons.scale_rounded,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    suffixText: 'kg',
                    validator: (v) => _validateNumericRange(v, 'weight', 20, 500),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildFitnessStep() {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final secondaryTextColor = isDarkMode ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Your fitness profile',
            style: AppTextStyles.headlineSmall.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            'Select your main goal and current activity level.',
            style: AppTextStyles.bodyMedium.copyWith(color: secondaryTextColor),
          ),
          const SizedBox(height: 24),
          Text(
            'What is your main goal?',
            style: AppTextStyles.titleSmall.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          _buildSelectionCard(
            title: 'Lose Weight',
            description: 'Burn fat, drop inches, and feel lighter',
            icon: Icons.trending_down_rounded,
            isSelected: _selectedGoal == 'Lose Weight',
            onTap: () => setState(() => _selectedGoal = 'Lose Weight'),
          ),
          _buildSelectionCard(
            title: 'Maintain Weight',
            description: 'Keep your current weight and build healthy habits',
            icon: Icons.trending_flat_rounded,
            isSelected: _selectedGoal == 'Maintain Weight',
            onTap: () => setState(() => _selectedGoal = 'Maintain Weight'),
          ),
          _buildSelectionCard(
            title: 'Gain Muscle',
            description: 'Build strength, density, and athletic muscle',
            icon: Icons.fitness_center_rounded,
            isSelected: _selectedGoal == 'Gain Muscle',
            onTap: () => setState(() => _selectedGoal = 'Gain Muscle'),
          ),
          const SizedBox(height: 20),
          Text(
            'Activity Level',
            style: AppTextStyles.titleSmall.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          _buildSelectionCard(
            title: 'Sedentary',
            description: 'Little to no daily physical activity',
            icon: Icons.airline_seat_recline_normal_rounded,
            isSelected: _selectedActivityLevel == 'Sedentary',
            onTap: () => setState(() => _selectedActivityLevel = 'Sedentary'),
          ),
          _buildSelectionCard(
            title: 'Lightly Active',
            description: 'Light exercise or active hobbies 1-3 days/week',
            icon: Icons.directions_walk_rounded,
            isSelected: _selectedActivityLevel == 'Lightly Active',
            onTap: () => setState(() => _selectedActivityLevel = 'Lightly Active'),
          ),
          _buildSelectionCard(
            title: 'Moderately Active',
            description: 'Moderate physical exercise 3-5 days/week',
            icon: Icons.directions_run_rounded,
            isSelected: _selectedActivityLevel == 'Moderately Active',
            onTap: () => setState(() => _selectedActivityLevel = 'Moderately Active'),
          ),
          _buildSelectionCard(
            title: 'Very Active',
            description: 'Intense or athletic training 6-7 days/week',
            icon: Icons.sports_gymnastics_rounded,
            isSelected: _selectedActivityLevel == 'Very Active',
            onTap: () => setState(() => _selectedActivityLevel = 'Very Active'),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildDietStep() {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final secondaryTextColor = isDarkMode ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Dietary Preferences',
            style: AppTextStyles.headlineSmall.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            'Tailor your experience further by telling us about your food choices.',
            style: AppTextStyles.bodyMedium.copyWith(color: secondaryTextColor),
          ),
          const SizedBox(height: 24),
          Text(
            'Food Preference',
            style: AppTextStyles.titleSmall.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _buildCompactSelectionCard(
                title: 'Vegetarian',
                icon: Icons.spa_rounded,
                isSelected: _selectedFoodPreference == 'Vegetarian',
                onTap: () => setState(() => _selectedFoodPreference = 'Vegetarian'),
              ),
              _buildCompactSelectionCard(
                title: 'Vegan',
                icon: Icons.eco_rounded,
                isSelected: _selectedFoodPreference == 'Vegan',
                onTap: () => setState(() => _selectedFoodPreference = 'Vegan'),
              ),
              _buildCompactSelectionCard(
                title: 'Non-Vegetarian',
                icon: Icons.restaurant_rounded,
                isSelected: _selectedFoodPreference == 'Non-Vegetarian',
                onTap: () => setState(() => _selectedFoodPreference = 'Non-Vegetarian'),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            'Allergies / Restrictions (Optional)',
            style: AppTextStyles.titleSmall.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            'Enter any allergies or items you avoid (e.g. peanuts, dairy, gluten).',
            style: AppTextStyles.bodySmall.copyWith(color: secondaryTextColor),
          ),
          const SizedBox(height: 8),
          _buildInputField(
            label: 'Allergies',
            hint: 'e.g. peanuts, dairy',
            controller: _allergiesController,
            icon: Icons.warning_amber_rounded,
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  // --- Step Indicator & Navigation Widget Builders ---

  Widget _buildStepIndicator() {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final activeColor = AppColors.primary;
    final inactiveColor = isDarkMode ? AppColors.borderDark : AppColors.borderLight;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20.0, horizontal: 24.0),
      child: Row(
        children: [
          _buildStepCircle(0, "Personal", activeColor, inactiveColor),
          _buildStepLine(0, activeColor, inactiveColor),
          _buildStepCircle(1, "Fitness", activeColor, inactiveColor),
          _buildStepLine(1, activeColor, inactiveColor),
          _buildStepCircle(2, "Preferences", activeColor, inactiveColor),
        ],
      ),
    );
  }

  Widget _buildStepCircle(int step, String label, Color activeColor, Color inactiveColor) {
    final isActive = _currentStep == step;
    final isCompleted = _currentStep > step;
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    final circleColor = isCompleted
        ? activeColor
        : (isActive ? activeColor : Colors.transparent);
    final borderStyleColor = isCompleted
        ? activeColor
        : (isActive ? activeColor : inactiveColor);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: circleColor,
            shape: BoxShape.circle,
            border: Border.all(
              color: borderStyleColor,
              width: 2.0,
            ),
          ),
          child: Center(
            child: isCompleted
                ? const Icon(Icons.check, color: Colors.white, size: 18)
                : Text(
                    "${step + 1}",
                    style: TextStyle(
                      color: isActive || isCompleted
                          ? Colors.white
                          : (isDarkMode ? AppColors.textSecondaryDark : AppColors.textSecondaryLight),
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: AppTextStyles.labelSmall.copyWith(
            color: isActive
                ? activeColor
                : (isDarkMode ? AppColors.textSecondaryDark : AppColors.textSecondaryLight),
            fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ],
    );
  }

  Widget _buildStepLine(int afterStep, Color activeColor, Color inactiveColor) {
    final isCompleted = _currentStep > afterStep;
    return Expanded(
      child: Container(
        margin: const EdgeInsets.only(bottom: 22, left: 8, right: 8),
        height: 2.0,
        color: isCompleted ? activeColor : inactiveColor,
      ),
    );
  }

  Widget _buildBottomNavBar() {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final borderStyleColor = isDarkMode ? AppColors.borderDark : AppColors.borderLight;

    return Container(
      padding: const EdgeInsets.all(24.0),
      decoration: BoxDecoration(
        color: isDarkMode ? AppColors.cardDark : AppColors.cardLight,
        border: Border(
          top: BorderSide(color: borderStyleColor),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Back Button
          if (_currentStep > 0)
            OutlinedButton(
              onPressed: _previousStep,
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 28),
                side: const BorderSide(color: AppColors.primary),
                shape: RoundedRectangleBorder(
                  borderRadius: AppTheme.borderRadiusLarge,
                ),
              ),
              child: const Text(
                'Back',
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            )
          else
            const SizedBox.shrink(),

          // Next / Submit Button
          ElevatedButton(
            onPressed: _nextStep,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 36),
              shape: RoundedRectangleBorder(
                borderRadius: AppTheme.borderRadiusLarge,
              ),
              elevation: 2,
            ),
            child: Text(
              _currentStep == 2 ? 'Submit' : 'Next',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- Common Input Field Widget ---

  Widget _buildInputField({
    required String label,
    required String hint,
    required TextEditingController controller,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    String? suffixText,
    String? Function(String?)? validator,
  }) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final fillColor = isDarkMode ? Colors.white.withValues(alpha: 0.05) : Colors.white.withValues(alpha: 0.6);
    final textColor = isDarkMode ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    final labelColor = isDarkMode ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;
    final fieldBorderRadius = BorderRadius.circular(20.0);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10.0),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        style: TextStyle(color: textColor),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: labelColor),
          hintText: hint,
          hintStyle: TextStyle(color: labelColor.withValues(alpha: 0.6)),
          prefixIcon: Icon(icon, color: AppColors.primary),
          suffixText: suffixText,
          suffixStyle: TextStyle(color: labelColor, fontWeight: FontWeight.bold),
          filled: true,
          fillColor: fillColor,
          contentPadding: const EdgeInsets.symmetric(vertical: 16.0, horizontal: 20.0),
          border: OutlineInputBorder(
            borderRadius: fieldBorderRadius,
            borderSide: BorderSide(
              color: isDarkMode ? Colors.white.withValues(alpha: 0.1) : Colors.black.withValues(alpha: 0.05),
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: fieldBorderRadius,
            borderSide: BorderSide(
              color: isDarkMode ? Colors.white.withValues(alpha: 0.1) : Colors.black.withValues(alpha: 0.05),
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: fieldBorderRadius,
            borderSide: const BorderSide(
              color: AppColors.primary,
              width: 2.0,
            ),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: fieldBorderRadius,
            borderSide: const BorderSide(
              color: AppColors.red,
            ),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: fieldBorderRadius,
            borderSide: const BorderSide(
              color: AppColors.red,
              width: 2.0,
            ),
          ),
        ),
        validator: validator,
      ),
    );
  }

  // --- Custom Selection Cards ---

  Widget _buildSelectionCard({
    required String title,
    String? description,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final cardBgColor = isSelected
        ? AppColors.primary.withValues(alpha: isDarkMode ? 0.15 : 0.08)
        : (isDarkMode ? Colors.white.withValues(alpha: 0.05) : Colors.white.withValues(alpha: 0.6));
    final cardBorderColor = isSelected
        ? AppColors.primary
        : (isDarkMode ? Colors.white.withValues(alpha: 0.1) : Colors.black.withValues(alpha: 0.05));
    final titleTextColor = isDarkMode ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    final descTextColor = isDarkMode ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;
    final cardBorderRadius = BorderRadius.circular(24.0);

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        borderRadius: cardBorderRadius,
        boxShadow: isDarkMode ? AppColors.shadowDark : AppColors.shadowLight,
      ),
      child: ClipRRect(
        borderRadius: cardBorderRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            decoration: BoxDecoration(
              color: cardBgColor,
              borderRadius: cardBorderRadius,
              border: Border.all(color: cardBorderColor, width: isSelected ? 2 : 1),
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onTap,
                borderRadius: cardBorderRadius,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    children: [
                      Icon(
                        icon,
                        color: isSelected ? AppColors.primary : descTextColor,
                        size: 28,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: AppTextStyles.titleMedium.copyWith(
                                color: isSelected ? AppColors.primary : titleTextColor,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (description != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                description,
                                style: AppTextStyles.bodySmall.copyWith(color: descTextColor),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (isSelected)
                        const Icon(
                          Icons.check_circle,
                          color: AppColors.primary,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCompactSelectionCard({
    required String title,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final cardBgColor = isSelected
        ? AppColors.primary.withValues(alpha: isDarkMode ? 0.15 : 0.08)
        : (isDarkMode ? Colors.white.withValues(alpha: 0.05) : Colors.white.withValues(alpha: 0.6));
    final cardBorderColor = isSelected
        ? AppColors.primary
        : (isDarkMode ? Colors.white.withValues(alpha: 0.1) : Colors.black.withValues(alpha: 0.05));
    final titleTextColor = isDarkMode ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    final descTextColor = isDarkMode ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;
    final cardBorderRadius = BorderRadius.circular(24.0);

    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          borderRadius: cardBorderRadius,
          boxShadow: isDarkMode ? AppColors.shadowDark : AppColors.shadowLight,
        ),
        child: ClipRRect(
          borderRadius: cardBorderRadius,
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              decoration: BoxDecoration(
                color: cardBgColor,
                borderRadius: cardBorderRadius,
                border: Border.all(color: cardBorderColor, width: isSelected ? 2 : 1),
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onTap,
                  borderRadius: cardBorderRadius,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16.0, horizontal: 8.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          icon,
                          color: isSelected ? AppColors.primary : descTextColor,
                          size: 28,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          title,
                          textAlign: TextAlign.center,
                          style: AppTextStyles.labelLarge.copyWith(
                            color: isSelected ? AppColors.primary : titleTextColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

