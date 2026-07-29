import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text_styles.dart';
import '../../app/theme/app_theme.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/dashboard_controller.dart';
import '../../widgets/app_bottom_nav_bar.dart';

class ProgressPage extends StatefulWidget {
  const ProgressPage({super.key});

  @override
  State<ProgressPage> createState() => _ProgressPageState();
}

class _ProgressPageState extends State<ProgressPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Weekly data
  List<_DayStats> _weeklyStats = [];
  bool _isLoadingWeekly = true;
  StreamSubscription? _weeklySubscription;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    dashboardController.addListener(_onDashboardUpdate);
    _loadWeeklyData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    dashboardController.removeListener(_onDashboardUpdate);
    _weeklySubscription?.cancel();
    super.dispose();
  }

  void _onDashboardUpdate() {
    if (mounted) setState(() {});
  }

  Future<void> _loadWeeklyData() async {
    final uid = authController.user?.uid;
    if (uid == null) return;

    setState(() => _isLoadingWeekly = true);

    try {
      final now = DateTime.now();
      final List<_DayStats> stats = [];

      // Fetch last 7 days of data from Firestore
      for (int i = 6; i >= 0; i--) {
        final day = now.subtract(Duration(days: i));
        final start = DateTime(day.year, day.month, day.day);
        final end = DateTime(day.year, day.month, day.day, 23, 59, 59, 999);

        // Query food logs for this day
        final foodSnap = await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('food_logs')
            .where('timestamp', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
            .where('timestamp', isLessThanOrEqualTo: Timestamp.fromDate(end))
            .get();

        final waterSnap = await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('water_logs')
            .where('timestamp', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
            .where('timestamp', isLessThanOrEqualTo: Timestamp.fromDate(end))
            .get();

        final exerciseSnap = await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('exercise_logs')
            .where('timestamp', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
            .where('timestamp', isLessThanOrEqualTo: Timestamp.fromDate(end))
            .get();

        double calories = 0;
        double protein = 0;
        double carbs = 0;
        double fat = 0;
        for (final doc in foodSnap.docs) {
          final d = doc.data();
          calories += (d['calories'] as num?)?.toDouble() ?? 0;
          protein += (d['protein'] as num?)?.toDouble() ?? 0;
          carbs += (d['carbs'] as num?)?.toDouble() ?? 0;
          fat += (d['fat'] as num?)?.toDouble() ?? 0;
        }

        int waterMl = 0;
        for (final doc in waterSnap.docs) {
          waterMl += (doc.data()['amountMl'] as num?)?.toInt() ?? 0;
        }

        double caloriesBurned = 0;
        int exerciseMinutes = 0;
        for (final doc in exerciseSnap.docs) {
          final d = doc.data();
          caloriesBurned += (d['caloriesBurned'] as num?)?.toDouble() ?? 0;
          exerciseMinutes += (d['durationMinutes'] as num?)?.toInt() ?? 0;
        }

        stats.add(_DayStats(
          date: day,
          calories: calories,
          waterMl: waterMl,
          caloriesBurned: caloriesBurned,
          exerciseMinutes: exerciseMinutes,
          protein: protein,
          carbs: carbs,
          fat: fat,
        ));
      }

      if (mounted) {
        setState(() {
          _weeklyStats = stats;
          _isLoadingWeekly = false;
        });
      }
    } catch (e) {
      debugPrint('ProgressPage: Error loading weekly data: $e');
      if (mounted) setState(() => _isLoadingWeekly = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Progress'),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primary,
          unselectedLabelColor: isDark
              ? AppColors.textSecondaryDark
              : AppColors.textSecondaryLight,
          indicatorColor: AppColors.primary,
          tabs: const [
            Tab(text: 'Overview'),
            Tab(text: 'Nutrition'),
            Tab(text: 'Activity'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadWeeklyData,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: _isLoadingWeekly
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : TabBarView(
              controller: _tabController,
              children: [
                _buildOverviewTab(isDark),
                _buildNutritionTab(isDark),
                _buildActivityTab(isDark),
              ],
            ),
      bottomNavigationBar: const AppBottomNavBar(currentPath: '/progress'),
    );
  }

  // ── TAB 1: Overview ──────────────────────────────────────────────────────
  Widget _buildOverviewTab(bool isDark) {
    return ListenableBuilder(
      listenable: dashboardController,
      builder: (context, _) {
        return SingleChildScrollView(
          padding: const EdgeInsets.all(AppTheme.space16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Today's snapshot
              _buildSectionTitle('Today at a Glance', isDark),
              const SizedBox(height: AppTheme.space12),
              _buildTodaySnapshotGrid(isDark),
              const SizedBox(height: AppTheme.space24),

              // Weight & BMI card
              _buildSectionTitle('Body Stats', isDark),
              const SizedBox(height: AppTheme.space12),
              _buildBodyStatsCard(isDark),
              const SizedBox(height: AppTheme.space24),

              // Weekly calorie trend
              _buildSectionTitle('This Week – Calories', isDark),
              const SizedBox(height: AppTheme.space12),
              _buildWeeklyBarChart(
                data: _weeklyStats.map((s) => s.calories).toList(),
                target: dashboardController.targetCalories,
                color: AppColors.primary,
                unit: 'kcal',
                isDark: isDark,
              ),
              const SizedBox(height: AppTheme.space24),

              // Weekly water trend
              _buildSectionTitle('This Week – Water', isDark),
              const SizedBox(height: AppTheme.space12),
              _buildWeeklyBarChart(
                data: _weeklyStats.map((s) => s.waterMl.toDouble()).toList(),
                target: dashboardController.targetWater.toDouble(),
                color: AppColors.info,
                unit: 'ml',
                isDark: isDark,
              ),
              const SizedBox(height: AppTheme.space32),
            ],
          ),
        );
      },
    );
  }

  // ── TAB 2: Nutrition ─────────────────────────────────────────────────────
  Widget _buildNutritionTab(bool isDark) {
    return ListenableBuilder(
      listenable: dashboardController,
      builder: (context, _) {
        final protein = dashboardController.consumedProtein;
        final carbs = dashboardController.consumedCarbs;
        final fat = dashboardController.consumedFat;
        final fiber = dashboardController.consumedFiber;
        final total = protein + carbs + fat;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(AppTheme.space16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionTitle('Today\'s Macro Breakdown', isDark),
              const SizedBox(height: AppTheme.space12),
              _buildMacroRingCard(
                  protein: protein, carbs: carbs, fat: fat, total: total, isDark: isDark),
              const SizedBox(height: AppTheme.space24),

              _buildSectionTitle('Macro Targets vs Consumed', isDark),
              const SizedBox(height: AppTheme.space12),
              _buildMacroProgressBar('Protein', protein,
                  dashboardController.targetProtein, const Color(0xFFEF4444), isDark),
              const SizedBox(height: AppTheme.space12),
              _buildMacroProgressBar('Carbs', carbs,
                  dashboardController.targetCarbs, const Color(0xFFF59E0B), isDark),
              const SizedBox(height: AppTheme.space12),
              _buildMacroProgressBar('Fat', fat, dashboardController.targetFat,
                  const Color(0xFF8B5CF6), isDark),
              const SizedBox(height: AppTheme.space12),
              _buildMacroProgressBar('Fiber', fiber,
                  dashboardController.targetFiber, const Color(0xFF10B981), isDark),
              const SizedBox(height: AppTheme.space24),

              _buildSectionTitle('Weekly Protein Trend', isDark),
              const SizedBox(height: AppTheme.space12),
              _buildWeeklyBarChart(
                data: _weeklyStats.map((s) => s.protein).toList(),
                target: dashboardController.targetProtein,
                color: const Color(0xFFEF4444),
                unit: 'g',
                isDark: isDark,
              ),
              const SizedBox(height: AppTheme.space32),
            ],
          ),
        );
      },
    );
  }

  // ── TAB 3: Activity ──────────────────────────────────────────────────────
  Widget _buildActivityTab(bool isDark) {
    final weeklyMinutes =
        _weeklyStats.fold<int>(0, (acc, s) => acc + s.exerciseMinutes);
    final weeklyBurned =
        _weeklyStats.fold<double>(0, (acc, s) => acc + s.caloriesBurned);
    final avgDailyMinutes = _weeklyStats.isNotEmpty
        ? (weeklyMinutes / _weeklyStats.length).round()
        : 0;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppTheme.space16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionTitle('Weekly Activity Summary', isDark),
          const SizedBox(height: AppTheme.space12),
          _buildActivitySummaryGrid(
            weeklyMinutes: weeklyMinutes,
            weeklyBurned: weeklyBurned,
            avgDailyMinutes: avgDailyMinutes,
            isDark: isDark,
          ),
          const SizedBox(height: AppTheme.space24),

          _buildSectionTitle('Exercise Minutes – This Week', isDark),
          const SizedBox(height: AppTheme.space12),
          _buildWeeklyBarChart(
            data:
                _weeklyStats.map((s) => s.exerciseMinutes.toDouble()).toList(),
            target: 30.0,
            color: AppColors.error,
            unit: 'min',
            isDark: isDark,
          ),
          const SizedBox(height: AppTheme.space24),

          _buildSectionTitle('Calories Burned – This Week', isDark),
          const SizedBox(height: AppTheme.space12),
          _buildWeeklyBarChart(
            data: _weeklyStats.map((s) => s.caloriesBurned).toList(),
            target: 300.0,
            color: Colors.deepOrange,
            unit: 'kcal',
            isDark: isDark,
          ),
          const SizedBox(height: AppTheme.space32),
        ],
      ),
    );
  }

  // ── Reusable Widgets ──────────────────────────────────────────────────────

  Widget _buildSectionTitle(String title, bool isDark) {
    return Text(
      title,
      style: AppTextStyles.titleMedium.copyWith(fontWeight: FontWeight.bold),
    );
  }

  Widget _buildTodaySnapshotGrid(bool isDark) {
    final items = [
      _SnapshotItem(
        label: 'Calories',
        value:
            '${dashboardController.consumedCalories.toStringAsFixed(0)} kcal',
        subValue: 'of ${dashboardController.targetCalories.toStringAsFixed(0)}',
        icon: Icons.local_fire_department_rounded,
        color: AppColors.primary,
        progress: dashboardController.calorieProgress,
      ),
      _SnapshotItem(
        label: 'Water',
        value: '${dashboardController.consumedWater} ml',
        subValue: 'of ${dashboardController.targetWater} ml',
        icon: Icons.water_drop_rounded,
        color: AppColors.info,
        progress: dashboardController.waterProgress,
      ),
      _SnapshotItem(
        label: 'Burned',
        value:
            '${dashboardController.burnedCalories.toStringAsFixed(0)} kcal',
        subValue:
            '${dashboardController.todayExerciseLogs.fold(0, (acc, l) => acc + l.durationMinutes)} min',
        icon: Icons.fitness_center_rounded,
        color: AppColors.error,
        progress: (dashboardController.burnedCalories / 300).clamp(0.0, 1.0),
      ),
      _SnapshotItem(
        label: 'Net Cal',
        value:
            '${dashboardController.netCalories.toStringAsFixed(0)} kcal',
        subValue: dashboardController.netCalories <= dashboardController.targetCalories
            ? '✅ On target'
            : '⚠️ Over target',
        icon: Icons.balance_rounded,
        color: dashboardController.netCalories <= dashboardController.targetCalories
            ? AppColors.primary
            : AppColors.warning,
        progress: (dashboardController.netCalories /
                dashboardController.targetCalories)
            .clamp(0.0, 1.0),
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1.5,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        return _buildSnapshotCard(item, isDark);
      },
    );
  }

  Widget _buildSnapshotCard(_SnapshotItem item, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF1E293B)
            : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: item.color.withValues(alpha: 0.25),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.15 : 0.04),
            blurRadius: 8,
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
              Icon(item.icon, color: item.color, size: 18),
              Text(
                '${(item.progress * 100).toStringAsFixed(0)}%',
                style: TextStyle(
                  color: item.color,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            item.value,
            style: AppTextStyles.titleSmall.copyWith(
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
          Text(
            item.subValue,
            style: AppTextStyles.labelSmall.copyWith(
              color: isDark
                  ? AppColors.textSecondaryDark
                  : AppColors.textSecondaryLight,
              fontSize: 10,
            ),
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: item.progress.clamp(0.0, 1.0),
              backgroundColor: item.color.withValues(alpha: 0.15),
              valueColor: AlwaysStoppedAnimation<Color>(item.color),
              minHeight: 4,
            ),
          ),
          Text(
            item.label,
            style: AppTextStyles.labelSmall.copyWith(
              color: isDark
                  ? AppColors.textSecondaryDark
                  : AppColors.textSecondaryLight,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBodyStatsCard(bool isDark) {
    final weight = dashboardController.currentWeight;
    final goalWeight = dashboardController.goalWeight;
    final bmi = dashboardController.userBmi;

    String bmiCategory = '';
    Color bmiColor = AppColors.primary;
    if (bmi != null) {
      if (bmi < 18.5) {
        bmiCategory = 'Underweight';
        bmiColor = AppColors.info;
      } else if (bmi < 25) {
        bmiCategory = 'Normal';
        bmiColor = AppColors.primary;
      } else if (bmi < 30) {
        bmiCategory = 'Overweight';
        bmiColor = AppColors.warning;
      } else {
        bmiCategory = 'Obese';
        bmiColor = AppColors.error;
      }
    }

    if (weight == null || weight <= 0) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.space16),
          child: Column(
            children: [
              const Icon(Icons.monitor_weight_outlined,
                  size: 40, color: AppColors.primary),
              const SizedBox(height: AppTheme.space8),
              Text(
                'No weight logged yet',
                style: AppTextStyles.bodyMedium.copyWith(
                  color: isDark
                      ? AppColors.textSecondaryDark
                      : AppColors.textSecondaryLight,
                ),
              ),
              const SizedBox(height: AppTheme.space4),
              Text(
                'Log your weight from the dashboard to track BMI and progress.',
                style: AppTextStyles.bodySmall.copyWith(
                  color: isDark
                      ? AppColors.textSecondaryDark
                      : AppColors.textSecondaryLight,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.space16),
        child: Row(
          children: [
            Expanded(
              child: _buildBodyStatItem(
                  'Current Weight', '${weight.toStringAsFixed(1)} kg',
                  AppColors.primary, isDark),
            ),
            if (goalWeight != null && goalWeight > 0) ...[
              const SizedBox(width: AppTheme.space12),
              Expanded(
                child: _buildBodyStatItem(
                    'Goal Weight', '${goalWeight.toStringAsFixed(1)} kg',
                    AppColors.secondary, isDark),
              ),
            ],
            if (bmi != null) ...[
              const SizedBox(width: AppTheme.space12),
              Expanded(
                child: _buildBodyStatItem(
                    'BMI ($bmiCategory)',
                    bmi.toStringAsFixed(1),
                    bmiColor,
                    isDark),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildBodyStatItem(
      String label, String value, Color color, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.space12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: AppTextStyles.titleMedium.copyWith(
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: AppTextStyles.labelSmall.copyWith(
              color: isDark
                  ? AppColors.textSecondaryDark
                  : AppColors.textSecondaryLight,
              fontSize: 10,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  /// Generic weekly bar chart using Flutter's built-in CustomPaint
  Widget _buildWeeklyBarChart({
    required List<double> data,
    required double target,
    required Color color,
    required String unit,
    required bool isDark,
  }) {
    final maxVal =
        [...data, target].reduce((a, b) => a > b ? a : b).clamp(1.0, double.infinity);

    final dayLabels = ['', '', '', '', '', '', ''];
    final now = DateTime.now();
    for (int i = 0; i < 7; i++) {
      final d = now.subtract(Duration(days: 6 - i));
      dayLabels[i] = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']
          [d.weekday - 1];
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.space16),
        child: Column(
          children: [
            SizedBox(
              height: 140,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(data.length, (i) {
                  final val = data[i];
                  final barHeight = (val / maxVal) * 100;
                  final isToday = i == data.length - 1;
                  final metTarget = val >= target;

                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          if (val > 0)
                            Text(
                              val >= 1000
                                  ? '${(val / 1000).toStringAsFixed(1)}k'
                                  : val.toStringAsFixed(0),
                              style: TextStyle(
                                fontSize: 8,
                                color: isDark
                                    ? AppColors.textSecondaryDark
                                    : AppColors.textSecondaryLight,
                              ),
                            ),
                          const SizedBox(height: 2),
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 600),
                            curve: Curves.easeOutCubic,
                            height: barHeight.clamp(4.0, 100.0),
                            decoration: BoxDecoration(
                              color: metTarget
                                  ? color
                                  : color.withValues(alpha: 0.4),
                              borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(4)),
                              border: isToday
                                  ? Border.all(color: color, width: 1.5)
                                  : null,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            dayLabels[i],
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: isToday
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              color: isToday
                                  ? color
                                  : (isDark
                                      ? AppColors.textSecondaryDark
                                      : AppColors.textSecondaryLight),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ),
            const SizedBox(height: AppTheme.space8),
            Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 4),
                Text('Met target', style: AppTextStyles.labelSmall),
                const SizedBox(width: 12),
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 4),
                Text('Below target', style: AppTextStyles.labelSmall),
                const Spacer(),
                Text(
                  'Target: ${target >= 1000 ? '${(target / 1000).toStringAsFixed(1)}k' : target.toStringAsFixed(0)} $unit',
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
      ),
    );
  }

  Widget _buildMacroRingCard({
    required double protein,
    required double carbs,
    required double fat,
    required double total,
    required bool isDark,
  }) {
    if (total <= 0) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.space16),
          child: Center(
            child: Text(
              'No food logged today. Add meals to see your macro breakdown.',
              style: AppTextStyles.bodyMedium.copyWith(
                color: isDark
                    ? AppColors.textSecondaryDark
                    : AppColors.textSecondaryLight,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    final macros = [
      _MacroItem('Protein', protein, total, const Color(0xFFEF4444), 'g'),
      _MacroItem('Carbs', carbs, total, const Color(0xFFF59E0B), 'g'),
      _MacroItem('Fat', fat, total, const Color(0xFF8B5CF6), 'g'),
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.space16),
        child: Column(
          children: [
            Row(
              children: macros.map((m) {
                return Expanded(
                  child: _buildMacroRingItem(m, isDark),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMacroRingItem(_MacroItem macro, bool isDark) {
    return Column(
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            SizedBox(
              width: 64,
              height: 64,
              child: CircularProgressIndicator(
                value: (macro.value / macro.total).clamp(0.0, 1.0),
                strokeWidth: 7,
                backgroundColor: macro.color.withValues(alpha: 0.15),
                valueColor: AlwaysStoppedAnimation<Color>(macro.color),
                strokeCap: StrokeCap.round,
              ),
            ),
            Text(
              '${macro.value.toStringAsFixed(0)}${macro.unit}',
              style: AppTextStyles.labelSmall.copyWith(
                fontWeight: FontWeight.bold,
                fontSize: 10,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTheme.space4),
        Text(
          macro.name,
          style: AppTextStyles.labelSmall.copyWith(
            color: macro.color,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          '${((macro.value / macro.total) * 100).toStringAsFixed(0)}%',
          style: AppTextStyles.labelSmall.copyWith(
            color: isDark
                ? AppColors.textSecondaryDark
                : AppColors.textSecondaryLight,
            fontSize: 10,
          ),
        ),
      ],
    );
  }

  Widget _buildMacroProgressBar(
      String label, double consumed, double target, Color color, bool isDark) {
    final progress = target > 0 ? (consumed / target).clamp(0.0, 1.0) : 0.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                      color: color, shape: BoxShape.circle),
                ),
                const SizedBox(width: 6),
                Text(label, style: AppTextStyles.bodyMedium),
              ],
            ),
            Text(
              '${consumed.toStringAsFixed(0)}g / ${target.toStringAsFixed(0)}g',
              style: AppTextStyles.labelSmall.copyWith(
                color: isDark
                    ? AppColors.textSecondaryDark
                    : AppColors.textSecondaryLight,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTheme.space4),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: progress,
            backgroundColor: color.withValues(alpha: 0.15),
            valueColor: AlwaysStoppedAnimation<Color>(color),
            minHeight: 10,
          ),
        ),
      ],
    );
  }

  Widget _buildActivitySummaryGrid({
    required int weeklyMinutes,
    required double weeklyBurned,
    required int avgDailyMinutes,
    required bool isDark,
  }) {
    final items = [
      {'label': 'Weekly Minutes', 'value': '$weeklyMinutes min', 'icon': Icons.timer_rounded, 'color': AppColors.error},
      {'label': 'Calories Burned', 'value': '${weeklyBurned.toStringAsFixed(0)} kcal', 'icon': Icons.local_fire_department_rounded, 'color': Colors.deepOrange},
      {'label': 'Avg Daily', 'value': '$avgDailyMinutes min', 'icon': Icons.trending_up_rounded, 'color': AppColors.secondary},
      {'label': 'Active Days', 'value': '${_weeklyStats.where((s) => s.exerciseMinutes > 0).length}/7', 'icon': Icons.calendar_today_rounded, 'color': AppColors.primary},
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 2.0,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        final color = item['color'] as Color;
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E293B) : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color.withValues(alpha: 0.25)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.15 : 0.04),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: color.withValues(alpha: 0.12),
                child: Icon(item['icon'] as IconData, color: color, size: 16),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      item['value'] as String,
                      style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      item['label'] as String,
                      style: AppTextStyles.labelSmall.copyWith(
                        color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ── Data Models ───────────────────────────────────────────────────────────────

class _DayStats {
  final DateTime date;
  final double calories;
  final int waterMl;
  final double caloriesBurned;
  final int exerciseMinutes;
  final double protein;
  final double carbs;
  final double fat;

  const _DayStats({
    required this.date,
    required this.calories,
    required this.waterMl,
    required this.caloriesBurned,
    required this.exerciseMinutes,
    required this.protein,
    required this.carbs,
    required this.fat,
  });
}

class _SnapshotItem {
  final String label;
  final String value;
  final String subValue;
  final IconData icon;
  final Color color;
  final double progress;

  const _SnapshotItem({
    required this.label,
    required this.value,
    required this.subValue,
    required this.icon,
    required this.color,
    required this.progress,
  });
}

class _MacroItem {
  final String name;
  final double value;
  final double total;
  final Color color;
  final String unit;

  const _MacroItem(this.name, this.value, this.total, this.color, this.unit);
}
