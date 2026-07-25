import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text_styles.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/dashboard_controller.dart';
import '../../controllers/exercise_controller.dart';
import '../../models/exercise_log.dart';
import '../../models/exercise_activity.dart';
import '../../utils/exercise_calculator.dart';
import 'widgets/add_edit_exercise_dialog.dart';
import 'widgets/exercise_detail_sheet.dart';
import 'widgets/set_workout_goals_dialog.dart';
import '../../widgets/app_bottom_nav_bar.dart';

class ExercisePage extends StatefulWidget {
  const ExercisePage({super.key});

  @override
  State<ExercisePage> createState() => _ExercisePageState();
}

class _ExercisePageState extends State<ExercisePage> with SingleTickerProviderStateMixin {
  late ExerciseController _exerciseController;
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  static const List<String> _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ];

  static const List<String> _weekdays = [
    'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'
  ];

  @override
  void initState() {
    super.initState();
    _exerciseController = ExerciseController();
    _tabController = TabController(length: 4, vsync: this);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final uid = authController.user?.uid;
      if (uid != null) {
        _exerciseController.init(uid);
      }
    });

    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.trim().toLowerCase();
      });
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    _exerciseController.dispose();
    super.dispose();
  }

  String _formatDateText(DateTime date) {
    final now = DateTime.now();
    final isToday = date.year == now.year && date.month == now.month && date.day == now.day;
    final yesterday = now.subtract(const Duration(days: 1));
    final isYesterday = date.year == yesterday.year && date.month == yesterday.month && date.day == yesterday.day;

    final monthName = _months[date.month - 1];

    if (isToday) {
      return 'Today, $monthName ${date.day}';
    } else if (isYesterday) {
      return 'Yesterday, $monthName ${date.day}';
    } else {
      final dayName = _weekdays[date.weekday - 1];
      return '$dayName, $monthName ${date.day}, ${date.year}';
    }
  }

  String _formatTimeText(DateTime date) {
    final hour = date.hour == 0 ? 12 : (date.hour > 12 ? date.hour - 12 : date.hour);
    final minute = date.minute.toString().padLeft(2, '0');
    final period = date.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $period';
  }

  String _formatFullDate(DateTime date) {
    final monthName = _months[date.month - 1];
    final timeStr = _formatTimeText(date);
    return '$monthName ${date.day}, ${date.year} ($timeStr)';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ListenableBuilder(
      listenable: _exerciseController,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
          appBar: AppBar(
            title: const Text('Exercise & Activity Tracker'),
            elevation: 0,
            backgroundColor: isDark ? AppColors.cardDark : AppColors.cardLight,
            surfaceTintColor: Colors.transparent,
            bottom: TabBar(
              controller: _tabController,
              isScrollable: true,
              indicatorColor: AppColors.primaryGreen,
              labelColor: AppColors.primaryGreen,
              unselectedLabelColor: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
              tabs: const [
                Tab(icon: Icon(Icons.dashboard_outlined), text: 'Exercise Home'),
                Tab(icon: Icon(Icons.grid_view), text: 'Activity Catalog'),
                Tab(icon: Icon(Icons.show_chart), text: 'History & Stats'),
                Tab(icon: Icon(Icons.auto_awesome), text: 'AI Coach'),
              ],
            ),
          ),
          body: Column(
            children: [
              // Top Date Navigation Bar
              _buildDateNavigationBar(context, _exerciseController, isDark),

              // Main Tab Views
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildExerciseHomeScreenTab(context, _exerciseController, isDark),
                    _buildActivityCatalogTab(context, _exerciseController, isDark),
                    _buildHistoryAndStatsTab(context, _exerciseController, isDark),
                    _buildAIRecommendationsTab(context, _exerciseController, isDark),
                  ],
                ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _openAddWorkoutModal(context),
            backgroundColor: AppColors.primaryGreen,
            icon: const Icon(Icons.add, color: Colors.white),
            label: const Text('Log Workout', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
          ),
          bottomNavigationBar: const AppBottomNavBar(currentPath: '/exercise'),
        );
      },
    );
  }

  // --- Date Navigation Header ---
  Widget _buildDateNavigationBar(BuildContext context, ExerciseController controller, bool isDark) {
    final selected = controller.selectedDate;
    final isToday = controller.isSelectedDateToday;
    final dateText = _formatDateText(selected);

    return Container(
      color: isDark ? AppColors.cardDark : AppColors.cardLight,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: const Icon(Icons.chevron_left),
            onPressed: () {
              controller.setSelectedDate(selected.subtract(const Duration(days: 1)));
            },
          ),
          InkWell(
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: selected,
                firstDate: DateTime(2020),
                lastDate: DateTime.now(),
              );
              if (picked != null) {
                controller.setSelectedDate(picked);
              }
            },
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(
                children: [
                  const Icon(Icons.calendar_today, size: 18, color: AppColors.primaryGreen),
                  const SizedBox(width: 8),
                  Text(
                    dateText,
                    style: AppTextStyles.titleSmall.copyWith(
                      fontWeight: FontWeight.bold,
                      color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Row(
            children: [
              if (!isToday)
                TextButton(
                  onPressed: () => controller.setSelectedDate(DateTime.now()),
                  child: const Text('Today', style: TextStyle(color: AppColors.primaryGreen, fontWeight: FontWeight.bold)),
                ),
              IconButton(
                icon: Icon(
                  Icons.chevron_right,
                  color: isToday ? Colors.grey : null,
                ),
                onPressed: isToday
                    ? null
                    : () {
                        controller.setSelectedDate(selected.add(const Duration(days: 1)));
                      },
              ),
            ],
          ),
        ],
      ),
    );
  }

  // --- SECTION HEADER HELPER ---
  Widget _buildSectionHeader(String title, IconData icon, bool isDark, {Widget? trailing}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppColors.primaryGreen.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, size: 18, color: AppColors.primaryGreen),
            ),
            const SizedBox(width: 10),
            Text(
              title,
              style: AppTextStyles.titleMedium.copyWith(
                fontWeight: FontWeight.bold,
                color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
              ),
            ),
          ],
        ),
        if (trailing != null) trailing,
      ],
    );
  }

  // --- TAB 1: EXERCISE HOME SCREEN (Renders all 5 task sections) ---
  Widget _buildExerciseHomeScreenTab(BuildContext context, ExerciseController controller, bool isDark) {
    if (controller.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. SECTION 1: TODAY'S WORKOUT
          _buildSectionHeader("Today's Workout", Icons.fitness_center, isDark),
          const SizedBox(height: 12),
          _buildTodaysWorkoutSection(context, controller, isDark),

          const SizedBox(height: 24),

          // 2. SECTION 2: EXERCISE CATEGORIES
          _buildSectionHeader("Exercise Categories", Icons.category_outlined, isDark),
          const SizedBox(height: 12),
          _buildExerciseCategoriesSection(context, controller, isDark),

          const SizedBox(height: 24),

          // 3. SECTION 3: RECENT WORKOUTS
          _buildSectionHeader(
            "Recent Workouts",
            Icons.history,
            isDark,
            trailing: TextButton(
              onPressed: () => _tabController.animateTo(2),
              child: const Text('View All', style: TextStyle(color: AppColors.primaryGreen, fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(height: 8),
          _buildRecentWorkoutsSection(context, controller, isDark),

          const SizedBox(height: 24),

          // 4. SECTION 4: RECOMMENDED WORKOUTS (PLACEHOLDER)
          _buildSectionHeader("Recommended Workouts", Icons.auto_awesome, isDark),
          const SizedBox(height: 12),
          _buildRecommendedWorkoutsSection(context, controller, isDark),

          const SizedBox(height: 24),

          // 5. SECTION: DAILY WORKOUT GOALS PROGRESS
          _buildSectionHeader(
            "Daily Workout Goals",
            Icons.flag,
            isDark,
            trailing: TextButton.icon(
              onPressed: () => _openSetGoalsDialog(context, controller),
              icon: const Icon(Icons.edit, size: 14, color: AppColors.primaryGreen),
              label: const Text('Set Goals', style: TextStyle(color: AppColors.primaryGreen, fontWeight: FontWeight.bold, fontSize: 12)),
            ),
          ),
          const SizedBox(height: 12),
          _buildDailyGoalsProgressCard(context, controller, isDark),

          const SizedBox(height: 24),

          // 6. SECTION 6: WORKOUT STATISTICS
          _buildSectionHeader("Workout Statistics", Icons.pie_chart_outline, isDark),
          const SizedBox(height: 12),
          _buildWorkoutStatisticsSection(context, controller, isDark),
        ],
      ),
    );
  }

  Widget _buildDailyGoalsProgressCard(BuildContext context, ExerciseController controller, bool isDark) {
    final stats = controller.stats;
    final int actualMinutes = stats['totalMinutes'] as int? ?? 0;
    final double actualCalories = (stats['totalCalories'] as double? ?? 0.0);
    final int actualCount = controller.selectedDateLogs.length;

    final int targetMins = controller.targetWorkoutMinutes;
    final double targetCals = controller.targetCaloriesBurned;
    final int targetCount = controller.targetWorkoutCount;

    final double minsRatio = (actualMinutes / targetMins).clamp(0.0, 1.0);
    final double calsRatio = (actualCalories / targetCals).clamp(0.0, 1.0);
    final double countRatio = (actualCount / targetCount).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : AppColors.cardLight,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
        boxShadow: isDark ? AppColors.shadowDark : AppColors.shadowLight,
      ),
      child: Column(
        children: [
          // Goal 1: Workout Minutes
          _buildGoalProgressRow(
            icon: Icons.timer,
            label: 'Workout Minutes',
            currentStr: '$actualMinutes mins',
            targetStr: '$targetMins mins',
            ratio: minsRatio,
            color: AppColors.blue,
            isDark: isDark,
          ),
          const SizedBox(height: 16),

          // Goal 2: Calories Burned
          _buildGoalProgressRow(
            icon: Icons.local_fire_department,
            label: 'Calories Burned',
            currentStr: '${actualCalories.round()} kcal',
            targetStr: '${targetCals.round()} kcal',
            ratio: calsRatio,
            color: AppColors.orange,
            isDark: isDark,
          ),
          const SizedBox(height: 16),

          // Goal 3: Number of Workouts
          _buildGoalProgressRow(
            icon: Icons.fitness_center,
            label: 'Number of Workouts',
            currentStr: '$actualCount logged',
            targetStr: '$targetCount goal',
            ratio: countRatio,
            color: AppColors.primaryGreen,
            isDark: isDark,
          ),
        ],
      ),
    );
  }

  Widget _buildGoalProgressRow({
    required IconData icon,
    required String label,
    required String currentStr,
    required String targetStr,
    required double ratio,
    required Color color,
    required bool isDark,
  }) {
    final int percent = (ratio * 100).round();
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(icon, size: 16, color: color),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                  ),
                ),
              ],
            ),
            Text(
              '$currentStr / $targetStr ($percent%)',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 12,
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 8,
            backgroundColor: color.withValues(alpha: 0.14),
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }

  void _openSetGoalsDialog(BuildContext context, ExerciseController controller) async {
    final result = await SetWorkoutGoalsDialog.show(
      context,
      initialTargetMinutes: controller.targetWorkoutMinutes,
      initialTargetCalories: controller.targetCaloriesBurned,
      initialTargetCount: controller.targetWorkoutCount,
    );

    if (result != null) {
      controller.setDailyWorkoutGoals(
        targetMinutes: result['targetMinutes'] as int,
        targetCalories: result['targetCalories'] as double,
        targetCount: result['targetCount'] as int,
      );
    }
  }

  // --- 1. TODAY'S WORKOUT SECTION ---
  Widget _buildTodaysWorkoutSection(BuildContext context, ExerciseController controller, bool isDark) {
    final stats = controller.stats;
    final logs = controller.filteredLogs;
    final totalCalories = stats['totalCalories'] as double;
    final totalMinutes = stats['totalMinutes'] as int;

    return Column(
      children: [
        // Summary Banner Card
        _buildSummaryBanner(totalCalories, totalMinutes, controller.selectedDateLogs.length, isDark),

        const SizedBox(height: 14),

        // Logged workouts list or empty state
        if (logs.isEmpty)
          _buildEmptyWorkoutsState(context, isDark)
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: logs.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final log = logs[index];
              return _buildWorkoutCard(context, controller, log, isDark);
            },
          ),
      ],
    );
  }

  // Summary Banner Header
  Widget _buildSummaryBanner(double totalCalories, int totalMinutes, int workoutCount, bool isDark) {
    final netCalories = dashboardController.netCalories;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [const Color(0xFF1E293B), const Color(0xFF0F172A)]
              : [AppColors.primaryGreen, const Color(0xFF0D8A54)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: isDark ? AppColors.shadowDark : AppColors.shadowLight,
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'WORKOUT ENERGY BURNED',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        '${totalCalories.round()}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 34,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Text(
                        'kcal',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.local_fire_department_rounded,
                  color: Colors.white,
                  size: 32,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(color: Colors.white24, height: 1),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStatMetric(
                icon: Icons.timer,
                label: 'Active Duration',
                value: ExerciseCalculator.formatDuration(totalMinutes),
              ),
              _buildStatMetric(
                icon: Icons.fitness_center,
                label: 'Sessions',
                value: '$workoutCount logged',
              ),
              _buildStatMetric(
                icon: Icons.pie_chart_outline,
                label: 'Net Balance',
                value: '${netCalories.round()} kcal',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatMetric({required IconData icon, required String label, required String value}) {
    return Column(
      children: [
        Row(
          children: [
            Icon(icon, color: Colors.white70, size: 14),
            const SizedBox(width: 4),
            Text(
              label,
              style: const TextStyle(color: Colors.white70, fontSize: 11),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
        ),
      ],
    );
  }

  Widget _buildEmptyWorkoutsState(BuildContext context, bool isDark) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : AppColors.cardLight,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
      ),
      child: Column(
        children: [
          Icon(
            Icons.directions_run_outlined,
            size: 52,
            color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
          ),
          const SizedBox(height: 12),
          Text(
            'No Workouts Logged Yet Today',
            style: AppTextStyles.titleSmall.copyWith(
              fontWeight: FontWeight.bold,
              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Log your morning jog, gym workout, or evening walk to update your daily net calorie balance.',
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySmall.copyWith(
              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () => _openAddWorkoutModal(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryGreen,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            icon: const Icon(Icons.add),
            label: const Text('Log Workout Now'),
          ),
        ],
      ),
    );
  }

  Widget _buildWorkoutCard(BuildContext context, ExerciseController controller, ExerciseLog log, bool isDark) {
    final timeStr = _formatTimeText(log.timestamp);
    IconData iconData = Icons.fitness_center;

    try {
      final act = defaultExerciseActivities.firstWhere(
        (a) => a.name.toLowerCase() == log.activityName.toLowerCase(),
      );
      iconData = act.icon;
    } catch (_) {}

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : AppColors.cardLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.primaryGreen.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(iconData, color: AppColors.primaryGreen, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        log.activityName,
                        style: AppTextStyles.titleSmall.copyWith(
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                        ),
                      ),
                    ),
                    Text(
                      '${log.caloriesBurned.round()} kcal',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: AppColors.orange,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    _buildChipBadge(log.category, AppColors.blue),
                    const SizedBox(width: 6),
                    _buildChipBadge(log.intensity, Colors.purple),
                    const SizedBox(width: 8),
                    Icon(Icons.timer, size: 13, color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight),
                    const SizedBox(width: 2),
                    Text(
                      ExerciseCalculator.formatDuration(log.durationMinutes),
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      timeStr,
                      style: TextStyle(
                        fontSize: 11,
                        color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                      ),
                    ),
                  ],
                ),
                if (log.notes != null && log.notes!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Note: ${log.notes}',
                    style: TextStyle(
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                      color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                    ),
                  ),
                ],
              ],
            ),
          ),
          PopupMenuButton<String>(
            icon: Icon(Icons.more_vert, color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight),
            onSelected: (val) async {
              if (val == 'edit') {
                _openEditWorkoutModal(context, controller, log);
              } else if (val == 'delete') {
                await controller.deleteExercise(log.id);
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(value: 'edit', child: Row(children: [Icon(Icons.edit, size: 18), SizedBox(width: 8), Text('Edit')])),
              const PopupMenuItem(value: 'delete', child: Row(children: [Icon(Icons.delete, color: Colors.red, size: 18), SizedBox(width: 8), Text('Delete', style: TextStyle(color: Colors.red))])),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildChipBadge(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: color),
      ),
    );
  }

  // --- 2. EXERCISE CATEGORIES SECTION ---
  Widget _buildExerciseCategoriesSection(BuildContext context, ExerciseController controller, bool isDark) {
    final categories = [
      {'id': 'walking', 'name': 'Walking', 'icon': Icons.directions_walk, 'color': AppColors.primaryGreen, 'desc': 'Casual & Brisk Walk'},
      {'id': 'running', 'name': 'Running', 'icon': Icons.directions_run, 'color': AppColors.orange, 'desc': 'Treadmill & Outdoor'},
      {'id': 'cycling', 'name': 'Cycling', 'icon': Icons.directions_bike, 'color': AppColors.blue, 'desc': 'Road & Indoor Spin'},
      {'id': 'swimming', 'name': 'Swimming', 'icon': Icons.pool, 'color': Colors.teal, 'desc': 'Pool Laps & Strokes'},
      {'id': 'yoga', 'name': 'Yoga', 'icon': Icons.self_improvement, 'color': Colors.purple, 'desc': 'Hatha & Vinyasa Flow'},
      {'id': 'strength', 'name': 'Strength Training', 'icon': Icons.fitness_center, 'color': AppColors.red, 'desc': 'Weights & Machines'},
      {'id': 'cardio', 'name': 'Cardio', 'icon': Icons.favorite, 'color': Colors.pink, 'desc': 'Aerobics & Elliptical'},
      {'id': 'hiit', 'name': 'HIIT', 'icon': Icons.flash_on, 'color': Colors.amber.shade800, 'desc': 'Interval Circuits'},
      {'id': 'stretching', 'name': 'Stretching', 'icon': Icons.accessibility_new, 'color': Colors.indigo, 'desc': 'Mobility & Recovery'},
      {'id': 'other', 'name': 'Other', 'icon': Icons.more_horiz, 'color': Colors.blueGrey, 'desc': 'Custom exercises'},
    ];

    return SizedBox(
      height: 130,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final cat = categories[index];
          final String catId = cat['id'] as String;
          final String catName = cat['name'] as String;
          final IconData catIcon = cat['icon'] as IconData;
          final Color catColor = cat['color'] as Color;
          final String catDesc = cat['desc'] as String;

          return InkWell(
            onTap: () {
              try {
                final activity = defaultExerciseActivities.firstWhere(
                  (a) => a.id == catId || a.name.toLowerCase() == catName.toLowerCase(),
                );
                _openExerciseDetailModal(context, activity);
              } catch (_) {
                _openAddWorkoutModal(context);
              }
            },
            borderRadius: BorderRadius.circular(16),
            child: Container(
              width: 145,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isDark ? AppColors.cardDark : AppColors.cardLight,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: catColor.withValues(alpha: 0.3)),
                boxShadow: [
                  BoxShadow(
                    color: catColor.withValues(alpha: 0.05),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: catColor.withValues(alpha: 0.14),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(catIcon, color: catColor, size: 20),
                      ),
                      Icon(Icons.chevron_right, size: 16, color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        catName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.titleSmall.copyWith(
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        catDesc,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10,
                          color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }


  // --- 3. RECENT WORKOUTS SECTION ---
  Widget _buildRecentWorkoutsSection(BuildContext context, ExerciseController controller, bool isDark) {
    final recentLogs = controller.historyLogs.take(3).toList();

    if (recentLogs.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isDark ? AppColors.cardDark : AppColors.cardLight,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
        ),
        child: Center(
          child: Text(
            'No recent workouts in history.',
            style: TextStyle(color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight),
          ),
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: recentLogs.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final log = recentLogs[index];
        final dateStr = _formatFullDate(log.timestamp);
        return ListTile(
          tileColor: isDark ? AppColors.cardDark : AppColors.cardLight,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: isDark ? AppColors.borderDark : AppColors.borderLight),
          ),
          leading: CircleAvatar(
            backgroundColor: AppColors.primaryGreen.withValues(alpha: 0.12),
            child: const Icon(Icons.history, color: AppColors.primaryGreen),
          ),
          title: Text(log.activityName, style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Text('$dateStr • ${log.durationMinutes} mins'),
          trailing: Text(
            '${log.caloriesBurned.round()} kcal',
            style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.orange),
          ),
        );
      },
    );
  }

  // --- 4. RECOMMENDED WORKOUTS SECTION (PLACEHOLDER) ---
  Widget _buildRecommendedWorkoutsSection(BuildContext context, ExerciseController controller, bool isDark) {
    final recommendations = [
      {
        'title': '30-min HIIT Fat Burn',
        'category': 'Cardio',
        'duration': 30,
        'calories': 260,
        'intensity': 'Vigorous',
        'icon': Icons.flash_on,
        'color': AppColors.orange,
      },
      {
        'title': '45-min Enduro Cycling',
        'category': 'Cardio',
        'duration': 45,
        'calories': 320,
        'intensity': 'Moderate',
        'icon': Icons.directions_bike,
        'color': AppColors.blue,
      },
      {
        'title': '20-min Morning Flow & Yoga',
        'category': 'Flexibility',
        'duration': 20,
        'calories': 85,
        'intensity': 'Light',
        'icon': Icons.self_improvement,
        'color': Colors.purple,
      },
      {
        'title': '40-min Strength & Resistance',
        'category': 'Strength',
        'duration': 40,
        'calories': 240,
        'intensity': 'Moderate',
        'icon': Icons.fitness_center,
        'color': AppColors.primaryGreen,
      },
    ];

    return SizedBox(
      height: 155,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: recommendations.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final rec = recommendations[index];
          final Color themeColor = rec['color'] as Color;

          return Container(
            width: 220,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isDark ? AppColors.cardDark : AppColors.cardLight,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(rec['icon'] as IconData, color: themeColor, size: 20),
                        const SizedBox(width: 6),
                        _buildChipBadge(rec['category'] as String, themeColor),
                      ],
                    ),
                    Text(
                      '~${rec['calories']} kcal',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: themeColor),
                    ),
                  ],
                ),
                Text(
                  rec['title'] as String,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.titleSmall.copyWith(
                    fontWeight: FontWeight.bold,
                    color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${rec['duration']}m • ${rec['intensity']}',
                      style: TextStyle(fontSize: 11, color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight),
                    ),
                    ElevatedButton(
                      onPressed: () {
                        // Quick prefill recommendation
                        try {
                          final activity = defaultExerciseActivities.firstWhere(
                            (a) => a.category == rec['category'],
                          );
                          _openExerciseDetailModal(context, activity);
                        } catch (_) {
                          _openAddWorkoutModal(context);
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: themeColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                        minimumSize: const Size(60, 28),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      child: const Text('Start', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // --- 5. WORKOUT STATISTICS SECTION ---
  Widget _buildWorkoutStatisticsSection(BuildContext context, ExerciseController controller, bool isDark) {
    final stats = controller.historyStats;
    final totalCals = (stats['totalCalories'] as double).round();
    final totalMins = stats['totalMinutes'] as int;
    final count = controller.historyLogs.length;

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.6,
      children: [
        _buildMetricCard('Total Calories Burned', '$totalCals kcal', Icons.local_fire_department, AppColors.orange, isDark),
        _buildMetricCard('Total Active Time', ExerciseCalculator.formatDuration(totalMins), Icons.timer, AppColors.blue, isDark),
        _buildMetricCard('Workout Sessions', '$count sessions', Icons.fitness_center, AppColors.primaryGreen, isDark),
        _buildMetricCard('Avg Burn Rate', '${stats['avgBurnRate']} kcal/m', Icons.speed, Colors.purple, isDark),
      ],
    );
  }

  // --- TAB 2: ACTIVITY CATALOG ---
  Widget _buildActivityCatalogTab(BuildContext context, ExerciseController controller, bool isDark) {
    final filteredCatalog = defaultExerciseActivities.where((act) {
      if (_searchQuery.isEmpty) return true;
      return act.name.toLowerCase().contains(_searchQuery) ||
          act.category.toLowerCase().contains(_searchQuery) ||
          act.description.toLowerCase().contains(_searchQuery);
    }).toList();

    return Column(
      children: [
        // Search Bar
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: TextField(
            controller: _searchController,
            style: TextStyle(color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight),
            decoration: InputDecoration(
              hintText: 'Search preset activities (e.g. Running, Yoga, HIIT)...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () => _searchController.clear(),
                    )
                  : null,
              filled: true,
              fillColor: isDark ? AppColors.cardDark : AppColors.cardLight,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
            ),
          ),
        ),

        // List of Activities
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: filteredCatalog.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final act = filteredCatalog[index];
              return InkWell(
                onTap: () => _openExerciseDetailModal(context, act),
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.cardDark : AppColors.cardLight,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.primaryGreen.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(act.icon, color: AppColors.primaryGreen, size: 24),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  act.name,
                                  style: AppTextStyles.titleSmall.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                _buildChipBadge(act.category, AppColors.blue),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              act.description,
                              style: AppTextStyles.bodySmall.copyWith(
                                color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'MET Values: Light (${act.metLight}) | Mod (${act.metModerate}) | Vig (${act.metVigorous})',
                              style: const TextStyle(fontSize: 11, color: AppColors.orange, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton.filledTonal(
                            tooltip: 'Exercise Details',
                            onPressed: () => _openExerciseDetailModal(context, act),
                            icon: const Icon(Icons.info_outline, color: AppColors.blue),
                          ),
                          const SizedBox(width: 4),
                          IconButton.filledTonal(
                            tooltip: 'Quick Log',
                            onPressed: () => _openAddWorkoutModal(context, preselected: act),
                            icon: const Icon(Icons.add, color: AppColors.primaryGreen),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // --- TAB 3: HISTORY & STATS ---
  Widget _buildHistoryAndStatsTab(BuildContext context, ExerciseController controller, bool isDark) {
    final historyLogs = controller.historyLogs;
    final stats = controller.historyStats;
    final totalCals = (stats['totalCalories'] as double).round();
    final totalMins = stats['totalMinutes'] as int;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Filter Duration Segmented Control
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Workout History Overview',
                style: AppTextStyles.titleMedium.copyWith(
                  fontWeight: FontWeight.bold,
                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                ),
              ),
              SegmentedButton<int>(
                segments: const [
                  ButtonSegment(value: 7, label: Text('7 Days')),
                  ButtonSegment(value: 30, label: Text('30 Days')),
                ],
                selected: {controller.historyRangeDays},
                onSelectionChanged: (set) {
                  controller.setHistoryRangeDays(set.first);
                },
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Aggregate Stats Cards Grid
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.6,
            children: [
              _buildMetricCard('Total Calories Burned', '$totalCals kcal', Icons.local_fire_department, AppColors.orange, isDark),
              _buildMetricCard('Total Active Time', ExerciseCalculator.formatDuration(totalMins), Icons.timer, AppColors.blue, isDark),
              _buildMetricCard('Total Sessions', '${historyLogs.length} workouts', Icons.fitness_center, AppColors.primaryGreen, isDark),
              _buildMetricCard('Avg Burn Rate', '${stats['avgBurnRate']} kcal/m', Icons.speed, Colors.purple, isDark),
            ],
          ),

          const SizedBox(height: 24),

          Text(
            'Recent Logged Sessions (${controller.historyRangeDays} Days)',
            style: AppTextStyles.titleSmall.copyWith(
              fontWeight: FontWeight.bold,
              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
            ),
          ),
          const SizedBox(height: 12),

          if (historyLogs.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(32.0),
                child: Text(
                  'No workout history found for past ${controller.historyRangeDays} days.',
                  style: TextStyle(color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight),
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: historyLogs.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final log = historyLogs[index];
                final dateStr = _formatShortDate(log.timestamp);
                final timeStr = _formatTime(log.timestamp);

                return Container(
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.cardDark : AppColors.cardLight,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    onTap: () {
                      try {
                        final activity = defaultExerciseActivities.firstWhere(
                          (a) => a.name.toLowerCase() == log.activityName.toLowerCase(),
                        );
                        _openExerciseDetailModal(context, activity);
                      } catch (_) {
                        _openEditWorkoutModal(context, controller, log);
                      }
                    },
                    leading: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.primaryGreen.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.fitness_center, color: AppColors.primaryGreen, size: 22),
                    ),
                    title: Row(
                      children: [
                        Expanded(
                          child: Text(
                            log.activityName,
                            style: AppTextStyles.titleSmall.copyWith(
                              fontWeight: FontWeight.bold,
                              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                            ),
                          ),
                        ),
                        _buildChipBadge(log.category, AppColors.blue),
                      ],
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Duration: ${log.durationMinutes} mins • Intensity: ${log.intensity}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Icon(Icons.calendar_today, size: 11, color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight),
                              const SizedBox(width: 3),
                              Text(
                                dateStr,
                                style: TextStyle(fontSize: 11, color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight),
                              ),
                              const SizedBox(width: 8),
                              Icon(Icons.access_time, size: 11, color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight),
                              const SizedBox(width: 3),
                              Text(
                                timeStr,
                                style: TextStyle(fontSize: 11, color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight),
                              ),
                            ],
                          ),
                          if (log.notes != null && log.notes!.isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Text(
                              'Notes: ${log.notes}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                fontStyle: FontStyle.italic,
                                color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${log.caloriesBurned.round()} kcal',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                            color: AppColors.orange,
                          ),
                        ),
                        PopupMenuButton<String>(
                          icon: Icon(Icons.more_vert, color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight),
                          onSelected: (val) async {
                            if (val == 'view') {
                              try {
                                final activity = defaultExerciseActivities.firstWhere(
                                  (a) => a.name.toLowerCase() == log.activityName.toLowerCase(),
                                );
                                _openExerciseDetailModal(context, activity);
                              } catch (_) {
                                _openEditWorkoutModal(context, controller, log);
                              }
                            } else if (val == 'edit') {
                              _openEditWorkoutModal(context, controller, log);
                            } else if (val == 'delete') {
                              await controller.deleteExercise(log.id, log.timestamp);
                            }
                          },
                          itemBuilder: (context) => [
                            const PopupMenuItem(
                              value: 'view',
                              child: Row(children: [Icon(Icons.info_outline, size: 18, color: AppColors.blue), SizedBox(width: 8), Text('View Details')]),
                            ),
                            const PopupMenuItem(
                              value: 'edit',
                              child: Row(children: [Icon(Icons.edit, size: 18), SizedBox(width: 8), Text('Edit Workout')]),
                            ),
                            const PopupMenuItem(
                              value: 'delete',
                              child: Row(children: [Icon(Icons.delete, color: Colors.red, size: 18), SizedBox(width: 8), Text('Delete Workout', style: TextStyle(color: Colors.red))]),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),

          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _buildMetricCard(String title, String value, IconData icon, Color color, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : AppColors.cardLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
            ),
          ),
        ],
      ),
    );
  }

  // --- TAB 4: AI RECOMMENDATIONS ---
  Widget _buildAIRecommendationsTab(BuildContext context, ExerciseController controller, bool isDark) {
    final insights = controller.getAIRecommendations();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // AI Header Banner
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isDark
                    ? [const Color(0xFF312E81), const Color(0xFF1E1B4B)]
                    : [const Color(0xFF4F46E5), const Color(0xFF3730A3)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                const Icon(Icons.auto_awesome, color: Colors.amber, size: 36),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'AI Fitness Coach Insights',
                        style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Personalized activity suggestions based on your net calorie balance, exercise log history, and health goal.',
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          Text(
            'Active Guidance & Recommendations',
            style: AppTextStyles.titleMedium.copyWith(
              fontWeight: FontWeight.bold,
              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
            ),
          ),
          const SizedBox(height: 12),

          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: insights.length,
            separatorBuilder: (_, __) => const SizedBox(height: 14),
            itemBuilder: (context, index) {
              final item = insights[index];
              final Color cardColor = item['color'] as Color? ?? AppColors.primaryGreen;

              return Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.cardDark : AppColors.cardLight,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: cardColor.withValues(alpha: 0.4)),
                  boxShadow: [
                    BoxShadow(
                      color: cardColor.withValues(alpha: 0.06),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(item['icon'] as IconData? ?? Icons.lightbulb, color: cardColor, size: 22),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            item['title'] as String? ?? 'Insight',
                            style: AppTextStyles.titleSmall.copyWith(
                              fontWeight: FontWeight.bold,
                              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: cardColor.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            item['category'] as String? ?? 'Advice',
                            style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: cardColor),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      item['message'] as String? ?? '',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                      ),
                    ),
                    if (item['suggestion'] != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.arrow_right_alt, color: AppColors.primaryGreen, size: 18),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Suggested Action: ${item['suggestion']}',
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primaryGreen),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),

          const SizedBox(height: 80),
        ],
      ),
    );
  }

  // --- Actions & Modals ---
  void _openAddWorkoutModal(BuildContext context, {ExerciseActivity? preselected}) async {
    final messenger = ScaffoldMessenger.of(context);
    final log = await AddEditExerciseDialog.show(
      context,
      initialDate: _exerciseController.selectedDate,
      preselectedActivity: preselected,
    );

    if (log != null) {
      await _exerciseController.logExercise(log);
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text('Logged "${log.activityName}" (${log.caloriesBurned.round()} kcal)'),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _openExerciseDetailModal(BuildContext context, ExerciseActivity activity) async {
    final messenger = ScaffoldMessenger.of(context);
    final log = await ExerciseDetailSheet.show(
      context,
      activity: activity,
      selectedDate: _exerciseController.selectedDate,
    );

    if (log != null) {
      await _exerciseController.logExercise(log);
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text('Logged "${log.activityName}" (${log.caloriesBurned.round()} kcal)'),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _openEditWorkoutModal(BuildContext context, ExerciseController controller, ExerciseLog log) async {
    final messenger = ScaffoldMessenger.of(context);
    final updatedLog = await AddEditExerciseDialog.show(
      context,
      existingLog: log,
      initialDate: log.timestamp,
    );

    if (updatedLog != null) {
      await controller.updateExercise(updatedLog);
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text('Updated "${updatedLog.activityName}"'),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  String _formatTime(DateTime dt) {
    final hour = dt.hour == 0 ? 12 : (dt.hour > 12 ? dt.hour - 12 : dt.hour);
    final minute = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $period';
  }

  String _formatShortDate(DateTime dt) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${months[dt.month - 1]} ${dt.day}, ${dt.year}';
  }
}
