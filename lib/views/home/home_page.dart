import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text_styles.dart';
import '../../app/theme/app_theme.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/dashboard_controller.dart';
import '../../models/food_log.dart';
import '../../models/exercise_log.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final Map<String, bool> _expandedMeals = {
    'Breakfast': false,
    'Lunch': false,
    'Dinner': false,
    'Snack': false,
  };
  bool _expandedWorkout = false;

  @override
  void initState() {
    super.initState();
    _initializeDashboard();
  }

  void _initializeDashboard() {
    final uid = authController.user?.uid;
    if (uid != null) {
      dashboardController.init(uid);
    }
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) {
      return '☀️ Good Morning';
    } else if (hour < 17) {
      return '🌤️ Good Afternoon';
    } else {
      return '🌙 Good Evening';
    }
  }

  String _formatDate(DateTime date) {
    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final days = [
      'Sunday',
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
    ];
    return '${days[date.weekday % 7]}, ${months[date.month - 1]} ${date.day}';
  }

  String _getDailyTip() {
    final tips = [
      'Staying hydrated improves concentration.',
      'Protein supports muscle recovery.',
      'Walking after meals may aid digestion.',
      'Drink a glass of water first thing in the morning to rehydrate your body.',
      'Eat slowly. It takes about 20 minutes for your brain to register that you are full.',
      'Avoid screen time 30 minutes before sleep to improve your sleep quality.',
      'Consistency is key! Every small healthy choice adds up to big results over time.',
      'Eat at least 2 servings of fruit each day.',
      'Reduce sugary drinks and highly processed snacks.',
      'Practice good posture while working.',
      'Manage stress with deep breathing, prayer, meditation, or journaling.',
      'Avoid smoking and limit alcohol if you drink.',
      'Brush and floss your teeth twice daily.',
    ];
    return tips[DateTime.now().day % tips.length];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('NutriAI'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            tooltip: 'Sign Out',
            onPressed: () => _showSignOutDialog(context),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: dashboardController,
        builder: (context, child) {
          if (dashboardController.hasError) {
            return _buildErrorView(
              context,
              dashboardController.errorMessage ?? 'Unable to connect to the server.',
              isDark,
            );
          }

          if (dashboardController.isLoading) {
            return _buildSkeletonLoader(isDark);
          }

          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () async {
              _initializeDashboard();
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(
                vertical: AppTheme.space8,
                horizontal: AppTheme.space8,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Greeting Card
                  _buildGreetingCard(isDark),

                  // 2. Today's Summary
                  _buildSummaryCard(isDark),

                  // 3. Calories Progress
                  _buildCalorieCard(isDark),

                  // 4. Water Progress
                  _buildWaterCard(isDark),

                  // 5. Today's Meals
                  _buildMealsCard(isDark),

                  // 6. Workout Summary
                  _buildWorkoutsCard(isDark),

                  // 6b. Weight Progress
                  _buildWeightCard(isDark),

                  // 7. Quick Actions
                  _buildQuickActionsCard(isDark),

                  // 8. AI Recommendation (Insights Carousel)
                  _buildInsightsCarousel(isDark),

                  // 9. Daily Tip Card
                  _buildDailyTipCard(isDark),

                  const SizedBox(height: AppTheme.space24),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // 1. Greeting Card Widget
  Widget _buildGreetingCard(bool isDark) {
    final dateStr = _formatDate(DateTime.now());
    final goal = dashboardController.userGoal;
    final streak = dashboardController.userStreak;

    return Card(
      elevation: 0,
      margin: const EdgeInsets.symmetric(
        horizontal: AppTheme.space8,
        vertical: AppTheme.space8,
      ),
      child: Container(
        padding: const EdgeInsets.all(AppTheme.space16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppColors.primary,
              AppColors.primary.withValues(alpha: 0.85),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20.0),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            _getGreeting(),
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: Colors.white.withValues(alpha: 0.9),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Text('👋', style: TextStyle(fontSize: 16)),
                        ],
                      ),
                      const SizedBox(height: AppTheme.space2),
                      Text(
                        dashboardController.userName,
                        style: AppTextStyles.headlineMedium.copyWith(
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: AppTheme.space4),
                      Text(
                        dateStr,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: Colors.white.withValues(alpha: 0.8),
                        ),
                      ),
                    ],
                  ),
                ),
                Hero(
                  tag: 'user-avatar',
                  child: CircleAvatar(
                    radius: 28,
                    backgroundColor: Colors.white.withValues(alpha: 0.2),
                    child: Text(
                      dashboardController.userName.isNotEmpty
                          ? dashboardController.userName[0].toUpperCase()
                          : 'U',
                      style: AppTextStyles.titleLarge.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.space16),
            const Divider(color: Colors.white24, height: 1),
            const SizedBox(height: AppTheme.space12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Goal',
                      style: AppTextStyles.labelSmall.copyWith(
                        color: Colors.white.withValues(alpha: 0.6),
                      ),
                    ),
                    const SizedBox(height: AppTheme.space2),
                    Text(
                      goal,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'Streak',
                      style: AppTextStyles.labelSmall.copyWith(
                        color: Colors.white.withValues(alpha: 0.6),
                      ),
                    ),
                    const SizedBox(height: AppTheme.space2),
                    Text(
                      '$streak Days 🔥',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: AppTheme.space12),
            Text(
              'Let\'s achieve your calorie goal today!',
              style: AppTextStyles.bodySmall.copyWith(
                color: Colors.white.withValues(alpha: 0.95),
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 2. Today's Summary Widget
  Widget _buildSummaryCard(bool isDark) {
    final activeMinutes = dashboardController.todayExerciseLogs.fold(
      0,
      (total, log) => total + log.durationMinutes,
    );

    return Card(
      margin: const EdgeInsets.symmetric(
        horizontal: AppTheme.space8,
        vertical: AppTheme.space8,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.space16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Today\'s Summary',
              style: AppTextStyles.titleMedium.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: AppTheme.space16),
            Row(
              children: [
                Expanded(
                  child: _buildSummaryItem(
                    'Consumed',
                    '${dashboardController.consumedCalories.toStringAsFixed(0)} kcal',
                    Icons.restaurant,
                    AppColors.secondary,
                    isDark,
                  ),
                ),
                const SizedBox(width: AppTheme.space12),
                Expanded(
                  child: _buildSummaryItem(
                    'Burned',
                    '${dashboardController.burnedCalories.toStringAsFixed(0)} kcal',
                    Icons.local_fire_department,
                    AppColors.error,
                    isDark,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.space12),
            Row(
              children: [
                Expanded(
                  child: _buildSummaryItem(
                    'Hydration',
                    '${dashboardController.consumedWater} ml',
                    Icons.water_drop,
                    AppColors.info,
                    isDark,
                  ),
                ),
                const SizedBox(width: AppTheme.space12),
                Expanded(
                  child: _buildSummaryItem(
                    'Exercise',
                    '$activeMinutes min',
                    Icons.fitness_center,
                    AppColors.primary,
                    isDark,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryItem(
    String label,
    String value,
    IconData icon,
    Color color,
    bool isDark,
  ) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.space12),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.borderDark.withValues(alpha: 0.3)
            : AppColors.backgroundLight,
        borderRadius: AppTheme.borderRadiusMedium,
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: color.withValues(alpha: 0.12),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: AppTheme.space12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: AppTextStyles.labelSmall.copyWith(
                    color: isDark
                        ? AppColors.textSecondaryDark
                        : AppColors.textSecondaryLight,
                  ),
                ),
                const SizedBox(height: AppTheme.space2),
                Text(
                  value,
                  style: AppTextStyles.bodyMedium.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // 3. Today's Nutrition Summary Card
  Widget _buildCalorieCard(bool isDark) {
    final calorieProgress = dashboardController.calorieProgress;
    final remaining = dashboardController.remainingCalories;

    return Card(
      margin: const EdgeInsets.symmetric(
        horizontal: AppTheme.space8,
        vertical: AppTheme.space8,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.space16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Today\'s Nutrition Summary',
              style: AppTextStyles.titleMedium.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: AppTheme.space16),
            Row(
              children: [
                Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 110,
                      height: 110,
                      child: CircularProgressIndicator(
                        value: calorieProgress.clamp(0.0, 1.0),
                        strokeWidth: 10,
                        backgroundColor: isDark
                            ? AppColors.borderDark
                            : AppColors.borderLight,
                        color: AppColors.primary,
                        strokeCap: StrokeCap.round,
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${(calorieProgress * 100).toStringAsFixed(0)}%',
                          style: AppTextStyles.headlineSmall.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'Completed',
                          style: AppTextStyles.labelSmall.copyWith(
                            color: isDark
                                ? AppColors.textSecondaryDark
                                : AppColors.textSecondaryLight,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(width: AppTheme.space24),
                Expanded(
                  child: Column(
                    children: [
                      _buildCalorieStatRow(
                        'Daily Target',
                        '${dashboardController.targetCalories.toStringAsFixed(0)} kcal',
                        isDark
                            ? AppColors.textSecondaryDark
                            : AppColors.textSecondaryLight,
                        Icons.gps_fixed,
                      ),
                      const Divider(height: 12),
                      _buildCalorieStatRow(
                        'Calories Consumed',
                        '+${dashboardController.consumedCalories.toStringAsFixed(0)} kcal',
                        AppColors.secondary,
                        Icons.restaurant,
                      ),
                      const Divider(height: 12),
                      _buildCalorieStatRow(
                        'Calories Remaining',
                        '${remaining.toStringAsFixed(0)} kcal',
                        AppColors.info,
                        Icons.hourglass_empty,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.space16),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.space12,
                vertical: AppTheme.space8,
              ),
              decoration: BoxDecoration(
                color: (remaining >= 0 ? AppColors.primary : AppColors.error)
                    .withValues(alpha: 0.08),
                borderRadius: AppTheme.borderRadiusSmall,
              ),
              child: Row(
                children: [
                  Icon(
                    remaining >= 0 ? Icons.check_circle : Icons.warning,
                    color: remaining >= 0 ? AppColors.primary : AppColors.error,
                    size: 16,
                  ),
                  const SizedBox(width: AppTheme.space8),
                  Expanded(
                    child: Text(
                      remaining >= 0
                          ? '${remaining.toStringAsFixed(0)} kcal remaining for today.'
                          : 'Over daily limit by ${(-remaining).toStringAsFixed(0)} kcal!',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: remaining >= 0
                            ? AppColors.primary
                            : AppColors.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppTheme.space16),
            _buildMacroBar(
              'Carbs',
              dashboardController.consumedCarbs,
              dashboardController.targetCarbs,
              AppColors.orange,
              isDark,
            ),
            const SizedBox(height: AppTheme.space8),
            _buildMacroBar(
              'Protein',
              dashboardController.consumedProtein,
              dashboardController.targetProtein,
              AppColors.primary,
              isDark,
            ),
            const SizedBox(height: AppTheme.space8),
            _buildMacroBar(
              'Fat',
              dashboardController.consumedFat,
              dashboardController.targetFat,
              Colors.purpleAccent,
              isDark,
            ),
            const SizedBox(height: AppTheme.space8),
            _buildMacroBar(
              'Fiber',
              dashboardController.consumedFiber,
              dashboardController.targetFiber,
              Colors.teal,
              isDark,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCalorieStatRow(
    String label,
    String value,
    Color valueColor,
    IconData icon,
  ) {
    return Row(
      children: [
        Icon(icon, size: 14, color: valueColor),
        const SizedBox(width: AppTheme.space8),
        Text(
          label,
          style: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w500),
        ),
        const Spacer(),
        Text(
          value,
          style: AppTextStyles.labelLarge.copyWith(
            color: valueColor,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildMacroBar(
    String name,
    double value,
    double target,
    Color color,
    bool isDark,
  ) {
    final progress = target > 0 ? (value / target) : 0.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(name, style: AppTextStyles.labelMedium),
            Text(
              '${value.toStringAsFixed(0)}g / ${target.toStringAsFixed(0)}g',
              style: AppTextStyles.labelMedium.copyWith(
                color: isDark
                    ? AppColors.textSecondaryDark
                    : AppColors.textSecondaryLight,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTheme.space4),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppTheme.radiusCircular),
          child: LinearProgressIndicator(
            value: progress.clamp(0.0, 1.0),
            backgroundColor: isDark
                ? AppColors.borderDark
                : AppColors.borderLight,
            color: color,
            minHeight: 6,
          ),
        ),
      ],
    );
  }

  // 4. Water Progress Card
  Widget _buildWaterCard(bool isDark) {
    final progress = dashboardController.waterProgress;
    final current = dashboardController.consumedWater;
    final target = dashboardController.targetWater;
    final remaining = (target - current).clamp(0, target);
    final percent = (progress * 100).toStringAsFixed(0);

    return Card(
      margin: const EdgeInsets.symmetric(
        horizontal: AppTheme.space8,
        vertical: AppTheme.space8,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.space16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Water Progress',
                  style: AppTextStyles.titleMedium.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Icon(Icons.water_drop, color: AppColors.info),
              ],
            ),
            const SizedBox(height: AppTheme.space16),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildWaterStatRow('Today\'s Goal', '$target ml', isDark),
                      const SizedBox(height: 8),
                      _buildWaterStatRow(
                        'Current Intake',
                        '$current ml',
                        isDark,
                        color: AppColors.info,
                      ),
                      const SizedBox(height: 8),
                      _buildWaterStatRow(
                        'Remaining Water',
                        '$remaining ml',
                        isDark,
                        color: remaining > 0
                            ? AppColors.warning
                            : AppColors.primary,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppTheme.space24),
                Stack(
                  alignment: Alignment.center,
                  children: [
                    TweenAnimationBuilder<double>(
                      tween: Tween<double>(
                        begin: 0.0,
                        end: progress.clamp(0.0, 1.0),
                      ),
                      duration: const Duration(milliseconds: 800),
                      curve: Curves.easeOutCubic,
                      builder: (context, val, child) {
                        return SizedBox(
                          width: 85,
                          height: 85,
                          child: CircularProgressIndicator(
                            value: val,
                            strokeWidth: 8,
                            backgroundColor: isDark
                                ? AppColors.borderDark
                                : AppColors.borderLight,
                            color: AppColors.info,
                            strokeCap: StrokeCap.round,
                          ),
                        );
                      },
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$percent%',
                          style: AppTextStyles.titleMedium.copyWith(
                            fontWeight: FontWeight.bold,
                            color: AppColors.info,
                          ),
                        ),
                        Text(
                          'Completed',
                          style: AppTextStyles.labelSmall.copyWith(
                            color: isDark
                                ? AppColors.textSecondaryDark
                                : AppColors.textSecondaryLight,
                            fontSize: 9,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: AppTheme.space20),
            Text(
              'Quick Add Water',
              style: AppTextStyles.labelMedium.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: AppTheme.space8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => dashboardController.logWater(250),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(
                        color: AppColors.info.withValues(alpha: 0.4),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Text(
                      '+250ml',
                      style: TextStyle(
                        color: AppColors.info,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => dashboardController.logWater(500),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(
                        color: AppColors.info.withValues(alpha: 0.4),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Text(
                      '+500ml',
                      style: TextStyle(
                        color: AppColors.info,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => dashboardController.logWater(750),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(
                        color: AppColors.info.withValues(alpha: 0.4),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Text(
                      '+750ml',
                      style: TextStyle(
                        color: AppColors.info,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => dashboardController.logWater(1000),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(
                        color: AppColors.info.withValues(alpha: 0.4),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Text(
                      '+1L',
                      style: TextStyle(
                        color: AppColors.info,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWaterStatRow(
    String label,
    String value,
    bool isDark, {
    Color? color,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: AppTextStyles.bodySmall.copyWith(
            color: isDark
                ? AppColors.textSecondaryDark
                : AppColors.textSecondaryLight,
          ),
        ),
        Text(
          value,
          style: AppTextStyles.bodyMedium.copyWith(
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  // 5. Today's Meals Section
  Widget _buildMealsCard(bool isDark) {
    final foodLogs = dashboardController.todayFoodLogs;

    final breakfastLogs = foodLogs
        .where((log) => log.mealType == 'Breakfast')
        .toList();
    final lunchLogs = foodLogs.where((log) => log.mealType == 'Lunch').toList();
    final dinnerLogs = foodLogs
        .where((log) => log.mealType == 'Dinner')
        .toList();
    final snackLogs = foodLogs.where((log) => log.mealType == 'Snack').toList();

    return Card(
      margin: const EdgeInsets.symmetric(
        horizontal: AppTheme.space8,
        vertical: AppTheme.space8,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.space16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Today\'s Meals',
              style: AppTextStyles.titleMedium.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: AppTheme.space16),
            _buildMealCategoryCard(
              'Breakfast',
              breakfastLogs,
              Icons.coffee_rounded,
              [Colors.orangeAccent, Colors.redAccent],
              isDark,
            ),
            const SizedBox(height: AppTheme.space12),
            _buildMealCategoryCard(
              'Lunch',
              lunchLogs,
              Icons.lunch_dining_rounded,
              [Colors.green, Colors.teal],
              isDark,
            ),
            const SizedBox(height: AppTheme.space12),
            _buildMealCategoryCard(
              'Dinner',
              dinnerLogs,
              Icons.dinner_dining_rounded,
              [Colors.indigo, Colors.purple],
              isDark,
            ),
            const SizedBox(height: AppTheme.space12),
            _buildMealCategoryCard(
              'Snacks',
              snackLogs,
              Icons.cookie_rounded,
              [Colors.amber, Colors.orange],
              isDark,
              backendKey: 'Snack',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMealCategoryCard(
    String title,
    List<FoodLog> logs,
    IconData icon,
    List<Color> gradientColors,
    bool isDark, {
    String backendKey = '',
  }) {
    final mealKey = backendKey.isNotEmpty ? backendKey : title;
    final isExpanded = _expandedMeals[mealKey] ?? false;
    final totalCalories = logs.fold(0.0, (total, log) => total + log.calories);
    final itemsCount = logs.length;

    return Container(
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.borderDark.withValues(alpha: 0.15)
            : AppColors.backgroundLight,
        borderRadius: AppTheme.borderRadiusMedium,
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: Column(
        children: [
          ListTile(
            onTap: () {
              setState(() {
                _expandedMeals[mealKey] = !isExpanded;
              });
            },
            leading: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: gradientColors,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: Colors.white, size: 24),
            ),
            title: Text(
              title,
              style: AppTextStyles.bodyLarge.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            subtitle: Text(
              itemsCount == 0
                  ? 'No meals added yet.'
                  : '$itemsCount ${itemsCount == 1 ? 'item' : 'items'} • ${totalCalories.toStringAsFixed(0)} kcal',
              style: AppTextStyles.bodySmall.copyWith(
                color: isDark
                    ? AppColors.textSecondaryDark
                    : AppColors.textSecondaryLight,
              ),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.add_circle, color: AppColors.primary),
                  onPressed: () =>
                      _showAddFoodDialog(context, defaultMealType: mealKey),
                  tooltip: 'Add Food',
                ),
                if (itemsCount > 0)
                  Icon(
                    isExpanded ? Icons.expand_less : Icons.expand_more,
                    color: isDark
                        ? AppColors.textSecondaryDark
                        : AppColors.textSecondaryLight,
                  ),
              ],
            ),
          ),
          if (isExpanded && itemsCount > 0)
            Container(
              padding: const EdgeInsets.only(left: 16, right: 16, bottom: 12),
              child: Column(
                children: [
                  const Divider(height: 12),
                  ...logs.map((log) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  log.name,
                                  style: AppTextStyles.bodyMedium.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  'P: ${log.protein.toStringAsFixed(0)}g F: ${log.fat.toStringAsFixed(0)}g C: ${log.carbs.toStringAsFixed(0)}g Fi: ${log.fiber.toStringAsFixed(0)}g',
                                  style: AppTextStyles.labelSmall.copyWith(
                                    color: isDark
                                        ? AppColors.textSecondaryDark
                                        : AppColors.textSecondaryLight,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            '${log.calories.toStringAsFixed(0)} kcal',
                            style: AppTextStyles.labelLarge.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.delete_outline,
                              color: AppColors.error,
                              size: 18,
                            ),
                            onPressed: () =>
                                dashboardController.deleteFoodLog(log.id),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
        ],
      ),
    );
  }

  // 6. Workout Summary Card
  Widget _buildWorkoutsCard(bool isDark) {
    final workoutLogs = dashboardController.todayExerciseLogs;
    final totalCaloriesBurned = dashboardController.burnedCalories;
    final totalDuration = workoutLogs.fold(
      0,
      (total, log) => total + log.durationMinutes,
    );
    final workoutsCount = workoutLogs.length;

    return Card(
      margin: const EdgeInsets.symmetric(
        horizontal: AppTheme.space8,
        vertical: AppTheme.space8,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.space16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Workout Summary',
                  style: AppTextStyles.titleMedium.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.add_circle,
                    color: AppColors.error,
                    size: 26,
                  ),
                  onPressed: () => _showAddWorkoutDialog(context),
                  tooltip: 'Add Workout',
                ),
              ],
            ),
            const SizedBox(height: AppTheme.space8),
            if (workoutLogs.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: AppTheme.space16),
                alignment: Alignment.center,
                child: Column(
                  children: [
                    Icon(
                      Icons.fitness_center,
                      size: 36,
                      color: isDark
                          ? AppColors.borderDark
                          : AppColors.borderLight,
                    ),
                    const SizedBox(height: AppTheme.space8),
                    Text(
                      'No workout logged today.',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: isDark
                            ? AppColors.textSecondaryDark
                            : AppColors.textSecondaryLight,
                      ),
                    ),
                  ],
                ),
              )
            else
              Container(
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.borderDark.withValues(alpha: 0.15)
                      : AppColors.backgroundLight,
                  borderRadius: AppTheme.borderRadiusMedium,
                  border: Border.all(
                    color: isDark
                        ? AppColors.borderDark
                        : AppColors.borderLight,
                  ),
                ),
                child: Column(
                  children: [
                    ListTile(
                      onTap: () {
                        setState(() {
                          _expandedWorkout = !_expandedWorkout;
                        });
                      },
                      leading: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AppColors.error, Colors.deepOrange],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.fitness_center_rounded,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                      title: Text(
                        workoutsCount == 1
                            ? '1 Workout completed'
                            : '$workoutsCount Workouts completed',
                        style: AppTextStyles.bodyLarge.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      subtitle: Text(
                        'Duration: $totalDuration mins • Burned: ${totalCaloriesBurned.toStringAsFixed(0)} kcal',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: isDark
                              ? AppColors.textSecondaryDark
                              : AppColors.textSecondaryLight,
                        ),
                      ),
                      trailing: Icon(
                        _expandedWorkout
                            ? Icons.expand_less
                            : Icons.expand_more,
                        color: isDark
                            ? AppColors.textSecondaryDark
                            : AppColors.textSecondaryLight,
                      ),
                    ),
                    if (_expandedWorkout)
                      Container(
                        padding: const EdgeInsets.only(
                          left: 16,
                          right: 16,
                          bottom: 12,
                        ),
                        child: Column(
                          children: [
                            const Divider(height: 12),
                            ...workoutLogs.map((log) {
                              return Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 4,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            log.activityName,
                                            style: AppTextStyles.bodyMedium
                                                .copyWith(
                                                  fontWeight: FontWeight.w600,
                                                ),
                                          ),
                                          Text(
                                            '${log.durationMinutes} mins',
                                            style: AppTextStyles.labelSmall
                                                .copyWith(
                                                  color: isDark
                                                      ? AppColors
                                                            .textSecondaryDark
                                                      : AppColors
                                                            .textSecondaryLight,
                                                ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Text(
                                      '-${log.caloriesBurned.toStringAsFixed(0)} kcal',
                                      style: AppTextStyles.labelLarge.copyWith(
                                        color: AppColors.error,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.delete_outline,
                                        color: AppColors.error,
                                        size: 18,
                                      ),
                                      onPressed: () => dashboardController
                                          .deleteExerciseLog(log.id),
                                    ),
                                  ],
                                ),
                              );
                            }),
                          ],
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

  // 6b. Weight Progress Card
  Widget _buildWeightCard(bool isDark) {
    final currentWeight = dashboardController.currentWeight;
    final goalWeight = dashboardController.goalWeight;
    final bmi = dashboardController.userBmi;
    final lastUpdated = dashboardController.weightLastUpdated;

    final bool hasData = currentWeight != null && currentWeight > 0;

    return Card(
      margin: const EdgeInsets.symmetric(
        horizontal: AppTheme.space8,
        vertical: AppTheme.space8,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.space16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Weight Progress',
                  style: AppTextStyles.titleMedium.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Icon(Icons.monitor_weight_outlined, color: AppColors.primary),
              ],
            ),
            const SizedBox(height: AppTheme.space16),
            if (!hasData)
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'No weight logged yet. Start tracking your weight journey to unlock BMI and target insights!',
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: isDark
                          ? AppColors.textSecondaryDark
                          : AppColors.textSecondaryLight,
                    ),
                  ),
                  const SizedBox(height: AppTheme.space16),
                  ElevatedButton.icon(
                    onPressed: () => _showLogWeightDialog(context),
                    icon: const Icon(Icons.add, color: Colors.white),
                    label: const Text('Log Weight'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ],
              )
            else
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Current Weight',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: isDark
                                  ? AppColors.textSecondaryDark
                                  : AppColors.textSecondaryLight,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${currentWeight.toStringAsFixed(1)} kg',
                            style: AppTextStyles.headlineMedium.copyWith(
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'Goal Weight',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: isDark
                                  ? AppColors.textSecondaryDark
                                  : AppColors.textSecondaryLight,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            goalWeight != null && goalWeight > 0
                                ? '${goalWeight.toStringAsFixed(1)} kg'
                                : 'Not Set',
                            style: AppTextStyles.headlineMedium.copyWith(
                              fontWeight: FontWeight.bold,
                              color: isDark ? Colors.white : Colors.black87,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTheme.space16),
                  const Divider(height: 1),
                  const SizedBox(height: AppTheme.space16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'BMI',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: isDark
                                  ? AppColors.textSecondaryDark
                                  : AppColors.textSecondaryLight,
                            ),
                          ),
                          const SizedBox(height: 4),
                          if (bmi != null)
                            Row(
                              children: [
                                Text(
                                  bmi.toStringAsFixed(1),
                                  style: AppTextStyles.titleMedium.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _getBmiStatusColor(
                                      bmi,
                                    ).withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    _getBmiStatus(bmi),
                                    style: AppTextStyles.labelSmall.copyWith(
                                      color: _getBmiStatusColor(bmi),
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            )
                          else
                            Text('N/A', style: AppTextStyles.titleMedium),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'Last Updated',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: isDark
                                  ? AppColors.textSecondaryDark
                                  : AppColors.textSecondaryLight,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            lastUpdated != null
                                ? _formatDate(lastUpdated)
                                : 'Never',
                            style: AppTextStyles.bodyMedium.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTheme.space16),
                  OutlinedButton.icon(
                    onPressed: () => _showLogWeightDialog(context),
                    icon: const Icon(Icons.edit, size: 16),
                    label: const Text('Update Weight'),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(
                        color: AppColors.primary.withValues(alpha: 0.5),
                      ),
                      foregroundColor: AppColors.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      minimumSize: const Size(double.infinity, 44),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  String _getBmiStatus(double bmi) {
    if (bmi < 18.5) return 'Underweight';
    if (bmi < 25) return 'Normal';
    if (bmi < 30) return 'Overweight';
    return 'Obese';
  }

  Color _getBmiStatusColor(double bmi) {
    if (bmi < 18.5) return Colors.blue;
    if (bmi < 25) return AppColors.success;
    if (bmi < 30) return AppColors.warning;
    return AppColors.error;
  }

  void _showLogWeightDialog(BuildContext context) {
    final currentWeight = dashboardController.currentWeight;
    final goalWeight = dashboardController.goalWeight;

    final weightController = TextEditingController(
      text: currentWeight != null && currentWeight > 0
          ? currentWeight.toString()
          : '',
    );
    final goalWeightController = TextEditingController(
      text: goalWeight != null && goalWeight > 0 ? goalWeight.toString() : '',
    );

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Log Weight'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: weightController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Current Weight (kg)',
                  suffixText: 'kg',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: goalWeightController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Goal Weight (kg)',
                  suffixText: 'kg',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () async {
                final weightVal = double.tryParse(weightController.text) ?? 0.0;
                final goalVal =
                    double.tryParse(goalWeightController.text) ?? 0.0;

                if (weightVal > 0) {
                  final navigator = Navigator.of(context);
                  await dashboardController.updateWeight(weightVal, goalVal);
                  navigator.pop();
                }
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  // 7. Quick Actions Card
  Widget _buildQuickActionsCard(bool isDark) {
    return Card(
      margin: const EdgeInsets.symmetric(
        horizontal: AppTheme.space8,
        vertical: AppTheme.space8,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.space16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Quick Actions',
              style: AppTextStyles.titleMedium.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: AppTheme.space16),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Row(
                children: [
                  _buildQuickActionButton(
                    'Add Meal',
                    Icons.restaurant_menu,
                    AppColors.primary,
                    isDark,
                    () => context.push('/food'),
                  ),
                  const SizedBox(width: 20),
                  _buildQuickActionButton(
                    'Scan Food',
                    Icons.qr_code_scanner,
                    Colors.teal,
                    isDark,
                    () => context.push('/scan-food'),
                  ),
                  const SizedBox(width: 20),
                  _buildQuickActionButton(
                    'Drink Water',
                    Icons.local_drink,
                    AppColors.info,
                    isDark,
                    () => context.push('/water'),
                  ),
                  const SizedBox(width: 20),
                  _buildQuickActionButton(
                    'Start Workout',
                    Icons.directions_run,
                    AppColors.error,
                    isDark,
                    () => context.push('/exercise'),
                  ),
                  const SizedBox(width: 20),
                  _buildQuickActionButton(
                    'AI Coach',
                    Icons.chat,
                    Colors.purple,
                    isDark,
                    () => context.push('/ai-chat'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActionButton(
    String label,
    IconData icon,
    Color color,
    bool isDark,
    VoidCallback onTap,
  ) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppTheme.radius16),
          child: Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: color.withValues(alpha: 0.25),
                width: 1,
              ),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
        ),
        const SizedBox(height: AppTheme.space8),
        Text(
          label,
          style: AppTextStyles.labelSmall.copyWith(
            fontWeight: FontWeight.w600,
            fontSize: 10,
          ),
        ),
      ],
    );
  }

  // 8. AI Recommendation Carousel Widget
  Widget _buildInsightsCarousel(bool isDark) {
    final insights = dashboardController.getPersonalizedInsights();

    return Card(
      margin: const EdgeInsets.symmetric(
        horizontal: AppTheme.space8,
        vertical: AppTheme.space8,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.space16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'AI Recommendation',
              style: AppTextStyles.titleMedium.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: AppTheme.space12),
            SizedBox(
              height: 100,
              child: PageView.builder(
                itemCount: insights.length,
                itemBuilder: (context, index) {
                  final insight = insights[index];
                  final color = insight['color'] as Color;
                  return Container(
                    margin: const EdgeInsets.only(right: 4),
                    padding: const EdgeInsets.all(AppTheme.space12),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          color.withValues(alpha: 0.12),
                          color.withValues(alpha: 0.04),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: AppTheme.borderRadiusMedium,
                      border: Border.all(
                        color: color.withValues(alpha: 0.25),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: color.withValues(alpha: 0.2),
                          child: Icon(
                            insight['icon'] as IconData,
                            color: color,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: AppTheme.space12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                insight['title'] as String,
                                style: AppTextStyles.titleSmall.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: AppTheme.space2),
                              Text(
                                insight['message'] as String,
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: isDark
                                      ? AppColors.textSecondaryDark
                                      : AppColors.textSecondaryLight,
                                  fontSize: 11,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 9. Daily Tip Card Widget
  Widget _buildDailyTipCard(bool isDark) {
    return Card(
      margin: const EdgeInsets.symmetric(
        horizontal: AppTheme.space8,
        vertical: AppTheme.space8,
      ),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppTheme.space16),
        decoration: BoxDecoration(
          color: isDark
              ? AppColors.borderDark.withValues(alpha: 0.1)
              : AppColors.secondaryGreen.withValues(alpha: 0.3),
          borderRadius: AppTheme.borderRadiusMedium,
          border: Border.all(
            color: AppColors.primary.withValues(alpha: 0.25),
            width: 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.lightbulb, color: AppColors.primary, size: 20),
                const SizedBox(width: AppTheme.space8),
                Text(
                  'Daily Tip',
                  style: AppTextStyles.titleSmall.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.space8),
            Text(
              _getDailyTip(),
              style: AppTextStyles.bodyMedium.copyWith(
                fontStyle: FontStyle.italic,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Dialogs for logging items
  void _showAddFoodDialog(
    BuildContext context, {
    String defaultMealType = 'Breakfast',
  }) {
    final nameController = TextEditingController();
    final caloriesController = TextEditingController();
    final proteinController = TextEditingController();
    final fatController = TextEditingController();
    final carbsController = TextEditingController();
    final fiberController = TextEditingController();
    String selectedMealType = defaultMealType;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              title: const Text('Log Meal'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(
                        labelText: 'Food Item Name',
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: selectedMealType,
                      decoration: const InputDecoration(labelText: 'Meal Type'),
                      items: ['Breakfast', 'Lunch', 'Dinner', 'Snack']
                          .map(
                            (type) => DropdownMenuItem(
                              value: type,
                              child: Text(type),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setStateDialog(() => selectedMealType = val);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: caloriesController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Calories (kcal)',
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: proteinController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Protein (g)',
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: carbsController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Carbs (g)',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: fatController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Fat (g)',
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: fiberController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Fiber (g)',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: () async {
                    final name = nameController.text.trim();
                    final cals =
                        double.tryParse(caloriesController.text) ?? 0.0;
                    final protein =
                        double.tryParse(proteinController.text) ?? 0.0;
                    final fat = double.tryParse(fatController.text) ?? 0.0;
                    final carbs = double.tryParse(carbsController.text) ?? 0.0;
                    final fiber = double.tryParse(fiberController.text) ?? 0.0;

                    if (name.isNotEmpty && cals > 0) {
                      final log = FoodLog(
                        id: '',
                        name: name,
                        calories: cals,
                        protein: protein,
                        fat: fat,
                        carbs: carbs,
                        fiber: fiber,
                        mealType: selectedMealType,
                        timestamp: DateTime.now(),
                      );
                      final navigator = Navigator.of(context);
                      await dashboardController.logFood(log);
                      navigator.pop();
                    }
                  },
                  child: const Text('Log'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showAddWorkoutDialog(BuildContext context) {
    final nameController = TextEditingController();
    final durationController = TextEditingController();
    final caloriesController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Log Workout'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Activity (e.g. Running)',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: durationController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Duration (minutes)',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: caloriesController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Calories Burned (kcal)',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () async {
                final name = nameController.text.trim();
                final dur = int.tryParse(durationController.text) ?? 0;
                final cals = double.tryParse(caloriesController.text) ?? 0.0;

                if (name.isNotEmpty && dur > 0 && cals > 0) {
                  final log = ExerciseLog(
                    id: '',
                    activityName: name,
                    durationMinutes: dur,
                    caloriesBurned: cals,
                    timestamp: DateTime.now(),
                  );
                  final navigator = Navigator.of(context);
                  await dashboardController.logExercise(log);
                  navigator.pop();
                }
              },
              child: const Text('Log'),
            ),
          ],
        );
      },
    );
  }

  void _showSignOutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to sign out from NutriAI?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await authController.signOut();
            },
            child: const Text(
              'Sign Out',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSkeletonLoader(bool isDark) {
    final shimmerColor = isDark ? Colors.grey[850]! : Colors.grey[300]!;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppTheme.space16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 120,
            width: double.infinity,
            decoration: BoxDecoration(
              color: shimmerColor,
              borderRadius: AppTheme.borderRadiusMedium,
            ),
          ),
          const SizedBox(height: 16),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.6,
            children: List.generate(
              4,
              (index) => Container(
                decoration: BoxDecoration(
                  color: shimmerColor,
                  borderRadius: AppTheme.borderRadiusMedium,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Container(
            height: 180,
            width: double.infinity,
            decoration: BoxDecoration(
              color: shimmerColor,
              borderRadius: AppTheme.borderRadiusMedium,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            height: 140,
            width: double.infinity,
            decoration: BoxDecoration(
              color: shimmerColor,
              borderRadius: AppTheme.borderRadiusMedium,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorView(BuildContext context, String message, bool isDark) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.space24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: AppColors.error,
              size: 64,
            ),
            const SizedBox(height: AppTheme.space16),
            Text(
              'Oops! Something went wrong',
              style: AppTextStyles.titleLarge.copyWith(
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppTheme.space8),
            Text(
              message,
              style: AppTextStyles.bodyMedium.copyWith(
                color: isDark
                    ? AppColors.textSecondaryDark
                    : AppColors.textSecondaryLight,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppTheme.space24),
            ElevatedButton.icon(
              onPressed: () => dashboardController.retry(),
              icon: const Icon(Icons.refresh_rounded, color: Colors.white),
              label: const Text('Retry'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
