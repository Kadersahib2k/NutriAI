import 'dart:async';
import 'dart:math';
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text_styles.dart';
import '../../app/theme/app_theme.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/dashboard_controller.dart';
import '../../models/water_log.dart';
import '../../models/exercise_log.dart';
import '../../models/reminder_settings.dart';
import '../../services/notification_service.dart';
import '../../widgets/water_quick_add_button.dart';
import '../../widgets/app_bottom_nav_bar.dart';
import '../../utils/health_calculator.dart';

class WaterPage extends StatefulWidget {
  const WaterPage({super.key});

  @override
  State<WaterPage> createState() => _WaterPageState();
}

class _WaterPageState extends State<WaterPage> with SingleTickerProviderStateMixin {
  late AnimationController _waveController;
  Stream<QuerySnapshot<Map<String, dynamic>>>? _summaryStream;

  // Reminder settings
  bool _remindersEnabled = false;
  String _startTime = '08:00';
  String _endTime = '20:00';
  int _intervalHours = 2;

  // Pre-configured time options for reminders
  final List<String> _timeOptions = [
    '06:00', '07:00', '08:00', '09:00', '10:00', '11:00',
    '12:00', '13:00', '14:00', '15:00', '16:00', '17:00',
    '18:00', '19:00', '20:00', '21:00', '22:00'
  ];

  @override
  void initState() {
    super.initState();
    // 1. Fluid wave animation controller
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();

    // 2. Load settings and weekly summaries
    _loadReminderSettings();
    _loadWeeklyHistory();
  }

  @override
  void dispose() {
    _waveController.dispose();
    super.dispose();
  }

  Future<void> _loadReminderSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      setState(() {
        _remindersEnabled = prefs.getBool('water_reminders_enabled') ?? false;
        _startTime = prefs.getString('water_reminders_start') ?? '08:00';
        _endTime = prefs.getString('water_reminders_end') ?? '20:00';
        _intervalHours = prefs.getInt('water_reminders_interval') ?? 2;
      });
    } catch (_) {}
  }

  Future<void> _saveReminderSettings() async {
    try {
      final settings = ReminderSettings(
        enabled: _remindersEnabled,
        startTime: _startTime,
        endTime: _endTime,
        intervalHours: _intervalHours,
      );

      // Trigger the local notification service framework
      await NotificationService.instance.scheduleHydrationReminders(settings);

      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('water_reminders_enabled', _remindersEnabled);
      await prefs.setString('water_reminders_start', _startTime);
      await prefs.setString('water_reminders_end', _endTime);
      await prefs.setInt('water_reminders_interval', _intervalHours);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Hydration reminders updated successfully!'),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
            duration: Duration(seconds: 1),
          ),
        );
      }
    } catch (_) {}
  }

  void _loadWeeklyHistory() {
    final uid = authController.user?.uid;
    if (uid != null) {
      _summaryStream = FirebaseFirestore.instance
          .collection('daily_summary')
          .doc(uid)
          .collection('days')
          .orderBy(FieldPath.documentId, descending: true)
          .limit(30)
          .snapshots();
    }
  }

  String _formatDateKey(DateTime date) {
    final year = date.year;
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  String _getAbbreviatedDay(int weekday) {
    switch (weekday) {
      case 1: return 'Mon';
      case 2: return 'Tue';
      case 3: return 'Wed';
      case 4: return 'Thu';
      case 5: return 'Fri';
      case 6: return 'Sat';
      case 7: return 'Sun';
      default: return '';
    }
  }

  List<Map<String, dynamic>> _getWeeklyBars(List<QueryDocumentSnapshot<Map<String, dynamic>>> docs) {
    final Map<String, Map<String, dynamic>> dayMap = {};
    for (final doc in docs) {
      dayMap[doc.id] = doc.data();
    }

    final List<Map<String, dynamic>> bars = [];
    final now = DateTime.now();

    for (int i = 6; i >= 0; i--) {
      final date = now.subtract(Duration(days: i));
      final dateStr = _formatDateKey(date);
      final dayName = _getAbbreviatedDay(date.weekday);

      int consumed = 0;
      int target = dashboardController.targetWater;

      if (dateStr == _formatDateKey(now)) {
        consumed = dashboardController.consumedWater;
        target = dashboardController.targetWater;
      } else if (dayMap.containsKey(dateStr)) {
        consumed = dayMap[dateStr]!['water'] as int? ?? 0;
        target = dayMap[dateStr]!['waterGoal'] as int? ?? target;
      }

      bars.add({
        'dateStr': dateStr,
        'dayLabel': dayName,
        'consumed': consumed,
        'target': target,
        'isToday': i == 0,
      });
    }

    return bars;
  }

  void _showCustomLogDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return const CustomWaterLogDialog();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
      appBar: AppBar(
        title: const Text('Hydration Dashboard'),
        elevation: 0,
        backgroundColor: Colors.transparent,
      ),
      body: ListenableBuilder(
        listenable: dashboardController,
        builder: (context, child) {
          final progress = dashboardController.waterProgress;
          final current = dashboardController.consumedWater;
          final target = dashboardController.targetWater;

          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _summaryStream,
            builder: (context, snapshot) {
              final summaryDocs = snapshot.data?.docs ?? [];
              final weeklyBars = _getWeeklyBars(summaryDocs);
              final isOffline = snapshot.hasData && (snapshot.data?.metadata.isFromCache ?? false);

              // Convert docs to maps for statistical evaluation
              final List<Map<String, dynamic>> dailySummaries = summaryDocs.map((doc) {
                final data = doc.data();
                data['dateStr'] = doc.id;
                return data;
              }).toList();

              final stats = HealthCalculator.calculateHydrationStats(
                dailySummaries: dailySummaries,
                todayIntakeMl: current,
              );

              return ListView(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                children: [
                  if (isOffline) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: AppColors.orange.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.orange.withValues(alpha: 0.3)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.cloud_off_rounded, color: AppColors.orange, size: 16),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Offline Mode: Data saved locally. Syncing soon...',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: isDark ? Colors.orange[200] : Colors.orange[800],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  // 1. Circular Progress Card
                  _buildCircularProgressCard(progress, current, target, isDark),
                  const SizedBox(height: 20),

                  // 1b. Exercise Hydration Target Adjustment Banner (Task 13 Integration)
                  if (dashboardController.exerciseHydrationOffset > 0) ...[
                    _buildExerciseHydrationBanner(
                      offsetMl: dashboardController.exerciseHydrationOffset,
                      workoutLogs: dashboardController.todayExerciseLogs,
                      isDark: isDark,
                    ),
                    const SizedBox(height: 20),
                  ],

                  // 2. Quick Log Actions
                  _buildLogActions(isDark),
                  const SizedBox(height: 20),

                  // 3. Hydration Streak & Weekly Chart
                  _buildStreakCard(
                    dashboardController.waterCurrentStreak,
                    dashboardController.waterBestStreak,
                    isDark,
                  ),
                  const SizedBox(height: 20),
                  _buildWeeklyChartCard(weeklyBars, isDark),
                  const SizedBox(height: 20),

                  // Hydration Statistics Grid
                  _buildStatsGridCard(stats, isDark),
                  const SizedBox(height: 20),

                  // 4. Personalized Goal Logic
                  _buildGoalFormulaCard(isDark),
                  const SizedBox(height: 20),

                  // 5. Today's History Log
                  _buildTodayLogHistory(isDark),
                  const SizedBox(height: 20),

                  // 6. Smart Reminders settings
                  _buildRemindersCard(isDark),
                  const SizedBox(height: 32),
                ],
              );
            },
          );
        },
      ),
      bottomNavigationBar: const AppBottomNavBar(currentPath: '/water'),
    );
  }

  Widget _buildExerciseHydrationBanner({
    required int offsetMl,
    required List<ExerciseLog> workoutLogs,
    required bool isDark,
  }) {
    final activeMins = workoutLogs.fold(0, (total, log) => total + log.durationMinutes);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [const Color(0xFF1E3A8A).withValues(alpha: 0.4), const Color(0xFF1E293B)]
              : [AppColors.blue.withValues(alpha: 0.12), AppColors.blue.withValues(alpha: 0.04)],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.blue.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.blue.withValues(alpha: 0.16),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.fitness_center, color: AppColors.blue, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      'Workout Hydration Boost',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.blue),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.blue,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '+$offsetMl ml',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 10),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Logged $activeMins active mins today. Water target increased by +$offsetMl ml to replenish fluids lost during exercise.',
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCircularProgressCard(double progress, int current, int target, bool isDark) {
    final remaining = (target - current).clamp(0, target);
    final percent = (progress * 100).toStringAsFixed(0);

    return _buildGlassCard(
      isDark: isDark,
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
      child: Column(
        children: [
          Text(
            "Today's Hydration Progress",
            style: AppTextStyles.titleMedium.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 24),
          // Circular progress ring
          Stack(
            alignment: Alignment.center,
            children: [
              // Liquid custom paint clipped inside a circle
              Container(
                width: 160,
                height: 160,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                ),
                child: ClipOval(
                  child: AnimatedBuilder(
                    animation: _waveController,
                    builder: (context, child) {
                      return CustomPaint(
                        painter: WavyWaterPainter(
                          progress: progress,
                          wavePhase: _waveController.value * 2 * pi,
                          liquidColor: AppColors.info.withValues(alpha: 0.15),
                        ),
                      );
                    },
                  ),
                ),
              ),
              // Main Circular Progress Indicator
              TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: progress.clamp(0.0, 1.0)),
                duration: const Duration(milliseconds: 1500),
                curve: Curves.easeOutCubic,
                builder: (context, value, child) {
                  return SizedBox(
                    width: 160,
                    height: 160,
                    child: CircularProgressIndicator(
                      value: value,
                      strokeWidth: 10,
                      backgroundColor: isDark ? Colors.white12 : Colors.grey[200],
                      valueColor: const AlwaysStoppedAnimation<Color>(AppColors.info),
                    ),
                  );
                },
              ),
              // Percentage text in the center
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$percent%',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                      color: isDark ? Colors.white : Colors.black87,
                      letterSpacing: -1,
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'Completed',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: AppColors.info,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 32),
          // Deficits & totals grid layout
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildProgressMetricCol(
                'Consumed',
                '$current ml',
                AppColors.info,
                isDark,
              ),
              Container(width: 1, height: 36, color: isDark ? AppColors.borderDark : AppColors.borderLight),
              _buildProgressMetricCol('Daily Goal', '$target ml', isDark ? Colors.white : Colors.black, isDark),
              Container(width: 1, height: 36, color: isDark ? AppColors.borderDark : AppColors.borderLight),
              _buildProgressMetricCol(
                'Remaining',
                '$remaining ml',
                remaining > 0 ? AppColors.warning : AppColors.primary,
                isDark,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProgressMetricCol(String label, String value, Color valueColor, bool isDark) {
    return Column(
      children: [
        Text(
          label,
          style: AppTextStyles.labelSmall.copyWith(
            color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: AppTextStyles.bodyMedium.copyWith(
            fontWeight: FontWeight.bold,
            color: valueColor,
          ),
        ),
      ],
    );
  }

  Widget _buildLogActions(bool isDark) {
    return _buildGlassCard(
      isDark: isDark,
      padding: const EdgeInsets.all(AppTheme.space16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Quick Log Intake',
            style: AppTextStyles.titleMedium.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Expanded(child: WaterQuickAddButton(amountMl: 100, label: '+100 ml')),
              const SizedBox(width: 8),
              const Expanded(child: WaterQuickAddButton(amountMl: 250, label: '+250 ml')),
              const SizedBox(width: 8),
              const Expanded(child: WaterQuickAddButton(amountMl: 500, label: '+500 ml')),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Expanded(child: WaterQuickAddButton(amountMl: 750, label: '+750 ml')),
              const SizedBox(width: 8),
              const Expanded(child: WaterQuickAddButton(amountMl: 1000, label: '+1 L')),
            ],
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: _showCustomLogDialog,
            icon: const Icon(Icons.add_circle_outline_rounded, color: Colors.white),
            label: const Text('Log Custom Intake Amount', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.info,
              padding: const EdgeInsets.symmetric(vertical: 12),
              minimumSize: const Size(double.infinity, 44),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStreakCard(int currentStreak, int bestStreak, bool isDark) {
    return _buildGlassCard(
      isDark: isDark,
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: AppColors.orange.withValues(alpha: 0.15),
            child: const Icon(Icons.local_fire_department_rounded, color: AppColors.orange, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Hydration Streak',
                  style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(
                      'Current: ',
                      style: TextStyle(
                        fontSize: 11,
                        color: isDark ? Colors.white60 : Colors.black54,
                      ),
                    ),
                    Text(
                      '$currentStreak Days 🔥',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppColors.orange,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Text(
                      'Best: ',
                      style: TextStyle(
                        fontSize: 11,
                        color: isDark ? Colors.white60 : Colors.black54,
                      ),
                    ),
                    Text(
                      '$bestStreak Days 🏆',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWeeklyChartCard(List<Map<String, dynamic>> weeklyData, bool isDark) {
    return _buildGlassCard(
      isDark: isDark,
      padding: const EdgeInsets.all(AppTheme.space16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Hydration Weekly History',
                style: AppTextStyles.titleMedium.copyWith(fontWeight: FontWeight.bold),
              ),
              const Icon(Icons.bar_chart_rounded, color: AppColors.info),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: weeklyData.map((day) {
              final consumed = day['consumed'] as int;
              final target = day['target'] as int;
              final progress = target > 0 ? (consumed / target) : 0.0;
              final isToday = day['isToday'] as bool;

              const double maxHeight = 100.0;
              final double filledHeight = (progress * maxHeight).clamp(0.0, maxHeight);

              return Column(
                children: [
                  Text(
                    '${(consumed / 1000.0).toStringAsFixed(1)}L',
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                      color: isToday ? AppColors.info : (isDark ? Colors.white60 : Colors.black54),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Stack(
                    alignment: Alignment.bottomCenter,
                    children: [
                      // BG Tube
                      Container(
                        width: 14,
                        height: maxHeight,
                        decoration: BoxDecoration(
                          color: isDark ? Colors.black26 : Colors.grey[200],
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      // Liquid tube
                      Container(
                        width: 14,
                        height: filledHeight,
                        decoration: BoxDecoration(
                          color: progress >= 1.0
                              ? AppColors.primary
                              : AppColors.info,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    day['dayLabel'] as String,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: isToday ? FontWeight.bold : FontWeight.normal,
                      color: isToday ? AppColors.info : (isDark ? Colors.white70 : Colors.black87),
                    ),
                  ),
                ],
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildGoalFormulaCard(bool isDark) {
    final weight = dashboardController.currentWeight ?? 70.0;
    final activityLevel = dashboardController.userActivityLevel;

    final int baseWater = (weight * 35).round();
    int adjustment = 0;
    switch (activityLevel) {
      case 'Lightly Active': adjustment = 250; break;
      case 'Moderately Active': adjustment = 500; break;
      case 'Very Active': adjustment = 1000; break;
      default: adjustment = 0;
    }

    final int computedGoal = baseWater + adjustment;

    return _buildGlassCard(
      isDark: isDark,
      padding: const EdgeInsets.all(AppTheme.space16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.settings_suggest_rounded, color: AppColors.info, size: 22),
              const SizedBox(width: 8),
              Text(
                'Personalized Goal Logic',
                style: AppTextStyles.titleMedium.copyWith(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const Divider(height: 20),
          Text(
            'Hydration goals are computed dynamically using your profile metrics for precise water replacement:',
            style: AppTextStyles.bodySmall.copyWith(
              color: isDark ? Colors.white70 : Colors.black87,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          _buildFormulaRow('Your Weight', '${weight.toStringAsFixed(1)} kg', isDark),
          _buildFormulaRow('Hydration Base Rate', '35 ml per kg', isDark),
          _buildFormulaRow('Base Water Target', '$baseWater ml', isDark, isHighlighted: true),
          const SizedBox(height: 6),
          _buildFormulaRow('Activity Level', activityLevel, isDark),
          _buildFormulaRow('Exercise Offset', '+$adjustment ml', isDark, isHighlighted: true),
          const Divider(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Calculated Water Goal:',
                style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.bold),
              ),
              Text(
                '$computedGoal ml / Day',
                style: AppTextStyles.titleMedium.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFormulaRow(String label, String value, bool isDark, {bool isHighlighted = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: AppTextStyles.bodySmall.copyWith(
              color: isDark ? Colors.white60 : Colors.black54,
            ),
          ),
          Text(
            value,
            style: AppTextStyles.bodySmall.copyWith(
              fontWeight: isHighlighted ? FontWeight.bold : FontWeight.normal,
              color: isHighlighted ? AppColors.info : (isDark ? Colors.white : Colors.black),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTodayLogHistory(bool isDark) {
    final logs = dashboardController.todayWaterLogs;

    // Calculate chronological running totals
    final sortedAscending = List<WaterLog>.from(logs)..sort((a, b) => a.timestamp.compareTo(b.timestamp));
    final Map<String, int> runningTotals = {};
    int accumulator = 0;
    for (final log in sortedAscending) {
      accumulator += log.amountMl;
      runningTotals[log.id] = accumulator;
    }

    return _buildGlassCard(
      isDark: isDark,
      padding: const EdgeInsets.all(AppTheme.space16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Today\'s Water Logs',
            style: AppTextStyles.titleMedium.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          if (logs.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Column(
                  children: [
                    Icon(Icons.water_drop_outlined, color: Colors.grey[400], size: 36),
                    const SizedBox(height: 8),
                    Text(
                      'No water logged today yet.',
                      style: TextStyle(color: Colors.grey[400], fontSize: 12),
                    ),
                  ],
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: logs.length,
              separatorBuilder: (context, index) => const Divider(height: 12, thickness: 0.5),
              itemBuilder: (context, index) {
                final log = logs[index];
                final timeStr = '${log.timestamp.hour.toString().padLeft(2, '0')}:${log.timestamp.minute.toString().padLeft(2, '0')}';
                final runningTotal = runningTotals[log.id] ?? 0;

                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.local_drink_rounded, color: AppColors.info, size: 18),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${log.amountMl} ml',
                              style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.bold),
                            ),
                            Text(
                              'Logged at $timeStr • Running: $runningTotal ml',
                              style: AppTextStyles.bodySmall.copyWith(
                                color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit_rounded, color: AppColors.info, size: 20),
                          onPressed: () => _showEditLogDialog(log.id, log.amountMl),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error, size: 20),
                          onPressed: () async {
                            try {
                              await dashboardController.deleteWaterLog(log.id);
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Water log removed.'),
                                    backgroundColor: AppColors.warning,
                                    behavior: SnackBarBehavior.floating,
                                    duration: Duration(seconds: 1),
                                  ),
                                );
                              }
                            } catch (e) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Failed to remove entry: Please check connection.'),
                                    backgroundColor: AppColors.error,
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );
                              }
                            }
                          },
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }

  void _showEditLogDialog(String logId, int currentAmount) {
    final controller = TextEditingController(text: currentAmount.toString());
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Edit Water Entry'),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Water Amount (ml)',
              suffixText: 'ml',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
             ElevatedButton(
              onPressed: () async {
                final amount = int.tryParse(controller.text.trim());
                if (amount != null && amount > 0 && amount <= 5000) {
                  try {
                    await dashboardController.updateWaterLog(logId, amount);
                    if (context.mounted) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Updated entry to $amount ml!'),
                          backgroundColor: AppColors.success,
                          behavior: SnackBarBehavior.floating,
                          duration: const Duration(seconds: 1),
                        ),
                      );
                    }
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Failed to update entry: Please check connection.'),
                          backgroundColor: AppColors.error,
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  }
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Please enter a valid amount (1 - 5000 ml).'),
                      backgroundColor: AppColors.error,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildRemindersCard(bool isDark) {
    return _buildGlassCard(
      isDark: isDark,
      padding: const EdgeInsets.all(AppTheme.space16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.notifications_active_rounded, color: AppColors.info, size: 22),
              const SizedBox(width: 8),
              Text(
                'Hydration Reminders',
                style: AppTextStyles.titleMedium.copyWith(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const Divider(height: 20),
          SwitchListTile(
            title: const Text('Smart Hydration Alerts'),
            subtitle: const Text('Remind me to drink water during the day'),
            value: _remindersEnabled,
            activeColor: AppColors.info,
            contentPadding: EdgeInsets.zero,
            onChanged: (val) {
              setState(() {
                _remindersEnabled = val;
              });
              _saveReminderSettings();
            },
          ),
          if (_remindersEnabled) ...[
            const Divider(height: 24),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Start Hour', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _startTime,
                            isExpanded: true,
                            items: _timeOptions.map((time) {
                              return DropdownMenuItem<String>(
                                value: time,
                                child: Text(time, style: const TextStyle(fontSize: 13)),
                              );
                            }).toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setState(() {
                                  _startTime = val;
                                });
                                _saveReminderSettings();
                              }
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('End Hour', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _endTime,
                            isExpanded: true,
                            items: _timeOptions.map((time) {
                              return DropdownMenuItem<String>(
                                value: time,
                                child: Text(time, style: const TextStyle(fontSize: 13)),
                              );
                            }).toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setState(() {
                                  _endTime = val;
                                });
                                _saveReminderSettings();
                              }
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Reminder Frequency', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<int>(
                      value: _intervalHours,
                      isExpanded: true,
                      items: const [
                        DropdownMenuItem<int>(value: 1, child: Text('Every 1 Hour', style: TextStyle(fontSize: 13))),
                        DropdownMenuItem<int>(value: 2, child: Text('Every 2 Hours', style: TextStyle(fontSize: 13))),
                        DropdownMenuItem<int>(value: 3, child: Text('Every 3 Hours', style: TextStyle(fontSize: 13))),
                        DropdownMenuItem<int>(value: 4, child: Text('Every 4 Hours', style: TextStyle(fontSize: 13))),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          setState(() {
                            _intervalHours = val;
                          });
                          _saveReminderSettings();
                        }
                      },
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Smart reminders schedule notifications locally and adjust alert spacings dynamically using your daily intake progress, activity offset, and weather parameters to maintain optimal cell hydration.',
              style: TextStyle(
                fontSize: 10,
                height: 1.4,
                color: isDark ? Colors.white60 : Colors.black54,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatsGridCard(Map<String, double> stats, bool isDark) {
    final double today = stats['today'] ?? 0;
    final double yesterday = stats['yesterday'] ?? 0;
    final double avg7 = stats['avg7'] ?? 0;
    final double avg30 = stats['avg30'] ?? 0;
    final double highest = stats['highest'] ?? 0;
    final double lowest = stats['lowest'] ?? 0;

    return _buildGlassCard(
      isDark: isDark,
      padding: const EdgeInsets.all(AppTheme.space16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.analytics_rounded, color: AppColors.info, size: 22),
              const SizedBox(width: 8),
              Text(
                'Hydration Statistics',
                style: AppTextStyles.titleMedium.copyWith(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const Divider(height: 24),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 2.2,
            children: [
              _buildStatTile('Today\'s Intake', '${(today / 1000).toStringAsFixed(2)} L', AppColors.info, isDark),
              _buildStatTile('Yesterday\'s Intake', '${(yesterday / 1000).toStringAsFixed(2)} L', isDark ? Colors.white60 : Colors.black54, isDark),
              _buildStatTile('7-Day Average', '${(avg7 / 1000).toStringAsFixed(2)} L', AppColors.primary, isDark),
              _buildStatTile('30-Day Average', '${(avg30 / 1000).toStringAsFixed(2)} L', AppColors.primary, isDark),
              _buildStatTile('Highest Intake', '${(highest / 1000).toStringAsFixed(2)} L', AppColors.success, isDark),
              _buildStatTile('Lowest Intake', '${(lowest / 1000).toStringAsFixed(2)} L', AppColors.orange, isDark),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatTile(String label, String value, Color color, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? Colors.black12 : Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white54 : Colors.black54,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGlassCard({
    required Widget child,
    required bool isDark,
    EdgeInsetsGeometry padding = const EdgeInsets.all(16),
  }) {
    final cardBg = isDark
        ? AppColors.cardDark.withValues(alpha: 0.85)
        : AppColors.cardLight.withValues(alpha: 0.85);
    final cardBorder = isDark ? AppColors.borderDark : AppColors.borderLight;

    return Container(
      decoration: BoxDecoration(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(24.0),
        boxShadow: isDark ? AppColors.shadowDark : AppColors.shadowLight,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24.0),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(24.0),
              border: Border.all(color: cardBorder),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

// ----------------------------------------------------
// Custom painter to draw wavy animated fluid container
// ----------------------------------------------------
class WavyWaterPainter extends CustomPainter {
  final double progress;
  final double wavePhase;
  final Color liquidColor;

  WavyWaterPainter({
    required this.progress,
    required this.wavePhase,
    required this.liquidColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = liquidColor
      ..style = PaintingStyle.fill;

    final path = Path();
    // Invert progress to draw height from the bottom of the container
    final y = size.height * (1.0 - progress.clamp(0.0, 1.0));

    path.moveTo(0, y);

    // Render smooth waves
    for (double x = 0; x <= size.width; x++) {
      final waveHeight = 5.0 * sin((x / size.width * 2 * pi) + wavePhase);
      path.lineTo(x, y + waveHeight);
    }

    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant WavyWaterPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.wavePhase != wavePhase ||
        oldDelegate.liquidColor != liquidColor;
  }
}

// ----------------------------------------------------
// Custom Dialog to log water in mL or L with validations
// ----------------------------------------------------
class CustomWaterLogDialog extends StatefulWidget {
  const CustomWaterLogDialog({super.key});

  @override
  State<CustomWaterLogDialog> createState() => _CustomWaterLogDialogState();
}

class _CustomWaterLogDialogState extends State<CustomWaterLogDialog> {
  final _controller = TextEditingController();
  String _selectedUnit = 'ml';
  String? _errorText;
  int _mlPreview = 0;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_updatePreview);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _updatePreview() {
    final input = _controller.text.trim();
    if (input.isEmpty) {
      setState(() {
        _mlPreview = 0;
        _errorText = null;
      });
      return;
    }

    final double? parsedVal = double.tryParse(input);
    if (parsedVal == null) {
      setState(() {
        _mlPreview = 0;
        _errorText = 'Please enter a valid number';
      });
      return;
    }

    if (parsedVal <= 0) {
      setState(() {
        _mlPreview = 0;
        _errorText = 'Amount must be greater than zero';
      });
      return;
    }

    int computedMl;
    if (_selectedUnit == 'L') {
      computedMl = (parsedVal * 1000).round();
    } else {
      computedMl = parsedVal.round();
    }

    setState(() {
      _mlPreview = computedMl;
      if (computedMl > 5000) {
        _errorText = 'Max single log limit is 5L / 5000ml';
      } else {
        _errorText = null;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.water_drop_rounded, color: AppColors.info, size: 24),
          SizedBox(width: 8),
          Text('Log Custom Water', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  autofocus: true,
                  decoration: InputDecoration(
                    labelText: 'Water Amount',
                    hintText: _selectedUnit == 'ml' ? 'e.g. 250' : 'e.g. 1.5',
                    errorText: _errorText,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedUnit,
                    items: const [
                      DropdownMenuItem(value: 'ml', child: Text('ml', style: TextStyle(fontWeight: FontWeight.bold))),
                      DropdownMenuItem(value: 'L', child: Text('L', style: TextStyle(fontWeight: FontWeight.bold))),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        setState(() {
                          _selectedUnit = val;
                        });
                        _updatePreview();
                      }
                    },
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_mlPreview > 0 && _errorText == null)
            Text(
              _selectedUnit == 'ml'
                  ? 'Equivalent to: ${(_mlPreview / 1000.0).toStringAsFixed(2)} L'
                  : 'Equivalent to: $_mlPreview ml',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: AppColors.info,
              ),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: (_errorText != null || _mlPreview <= 0 || _isSubmitting)
              ? null
              : () async {
                  setState(() => _isSubmitting = true);
                  try {
                    await dashboardController.logWater(_mlPreview);
                    if (context.mounted) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).clearSnackBars();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Logged $_mlPreview ml of water!'),
                          backgroundColor: AppColors.success,
                          behavior: SnackBarBehavior.floating,
                          duration: const Duration(seconds: 1),
                        ),
                      );
                    }
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Failed to log water: Please check connection or permissions.'),
                          backgroundColor: AppColors.error,
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  } finally {
                    if (mounted) {
                      setState(() => _isSubmitting = false);
                    }
                  }
                },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.info,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          child: const Text('Log Intake', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }
}
