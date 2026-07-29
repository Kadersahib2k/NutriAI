import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../controllers/reminder_controller.dart';
import '../../../controllers/daily_habit_score_controller.dart';
import '../../../controllers/habit_streak_controller.dart';
import '../../../models/habit_streak_model.dart';

class RemindersHabitsDashboardWidget extends StatefulWidget {
  const RemindersHabitsDashboardWidget({super.key});

  @override
  State<RemindersHabitsDashboardWidget> createState() => _RemindersHabitsDashboardWidgetState();
}

class _RemindersHabitsDashboardWidgetState extends State<RemindersHabitsDashboardWidget> {
  @override
  void initState() {
    super.initState();
    reminderController.addListener(_onUpdate);
    dailyHabitScoreController.addListener(_onUpdate);
    habitStreakController.addListener(_onUpdate);

    // Initial load
    reminderController.init();
    dailyHabitScoreController.init();
    habitStreakController.init();
  }

  @override
  void dispose() {
    reminderController.removeListener(_onUpdate);
    dailyHabitScoreController.removeListener(_onUpdate);
    habitStreakController.removeListener(_onUpdate);
    super.dispose();
  }

  void _onUpdate() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final subtextColor = isDark ? Colors.grey[400]! : const Color(0xFF64748B);
    const emeraldAccent = Color(0xFF10B981);
    const purpleAccent = Color(0xFF8B5CF6);

    final scoreModel = dailyHabitScoreController.score;
    final overallStreak = habitStreakController.getStreak(StreakCategory.overallHealthyDays);
    final nextReminder = _getNextUpcomingReminder();
    final todaySchedule = _getTodaySchedule();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section Title & Manage Button
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                const Icon(Icons.notifications_active_rounded, color: emeraldAccent, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Reminders & Habit Hub',
                  style: TextStyle(
                    color: textColor,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    letterSpacing: -0.5,
                  ),
                ),
              ],
            ),
            GestureDetector(
              onTap: () => context.push('/reminders'),
              child: const Text(
                'Reminder Center',
                style: TextStyle(
                  color: emeraldAccent,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // 1 & 2: Top Dual Metrics Row (Next Reminder + Habit Score)
        Row(
          children: [
            // Next Reminder Card
            Expanded(
              child: _buildMetricCard(
                isDark: isDark,
                cardColor: cardColor,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: const Color(0xFF3B82F6).withValues(alpha: 0.15),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.access_time_filled_rounded, color: Color(0xFF3B82F6), size: 16),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'NEXT REMINDER',
                          style: TextStyle(color: subtextColor, fontSize: 10, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      nextReminder['title'] ?? 'No Reminders',
                      style: TextStyle(color: textColor, fontSize: 14, fontWeight: FontWeight.bold),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      nextReminder['time'] ?? 'All caught up!',
                      style: const TextStyle(color: Color(0xFF3B82F6), fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),

            // Habit Score Circular Gauge Card
            Expanded(
              child: GestureDetector(
                onTap: () => context.push('/habits/score'),
                child: _buildMetricCard(
                  isDark: isDark,
                  cardColor: cardColor,
                  child: Row(
                    children: [
                      SizedBox(
                        height: 48,
                        width: 48,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            CircularProgressIndicator(
                              value: scoreModel.circularProgress,
                              strokeWidth: 5.0,
                              backgroundColor: isDark ? Colors.white10 : Colors.grey[200],
                              valueColor: const AlwaysStoppedAnimation<Color>(emeraldAccent),
                            ),
                            Text(
                              '${scoreModel.totalScore}',
                              style: TextStyle(color: textColor, fontSize: 14, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('HABIT SCORE', style: TextStyle(color: subtextColor, fontSize: 10, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 2),
                            Text(
                              scoreModel.scoreGrade,
                              style: const TextStyle(color: emeraldAccent, fontSize: 12, fontWeight: FontWeight.bold),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text('/ 100 total pts', style: TextStyle(color: subtextColor, fontSize: 10)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 10),

        // 3. Active Streak Hero Card
        if (overallStreak != null)
          GestureDetector(
            onTap: () => context.push('/habits/streaks'),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF8B5CF6), Color(0xFF6D28D9)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: purpleAccent.withValues(alpha: 0.25),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                children: [
                  const Icon(Icons.local_fire_department_rounded, color: Colors.amber, size: 28),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Text(
                              'Active Healthy Streak',
                              style: TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                              decoration: BoxDecoration(
                                color: Colors.amber.withValues(alpha: 0.25),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'BEST: ${overallStreak.longestStreak} DAYS',
                                style: const TextStyle(color: Colors.amber, fontSize: 9, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${overallStreak.currentStreak} Days Streak Active 🔥',
                          style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white, size: 14),
                ],
              ),
            ),
          ),

        const SizedBox(height: 12),

        // 4. Today's Schedule Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.grey[200]!,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Today\'s Reminder Schedule', style: TextStyle(color: textColor, fontSize: 14, fontWeight: FontWeight.bold)),
                  Text('${todaySchedule.length} Slots', style: TextStyle(color: subtextColor, fontSize: 11, fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: todaySchedule.map((item) {
                    return Container(
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: (item['isNext'] as bool? ?? false)
                            ? emeraldAccent.withValues(alpha: 0.15)
                            : (isDark ? const Color(0xFF0F172A) : Colors.grey[100]),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: (item['isNext'] as bool? ?? false) ? emeraldAccent : Colors.transparent,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(item['icon'] as IconData? ?? Icons.notifications_rounded, size: 14, color: emeraldAccent),
                          const SizedBox(width: 6),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(item['title'] as String? ?? '', style: TextStyle(color: textColor, fontSize: 11, fontWeight: FontWeight.bold)),
                              Text(item['time'] as String? ?? '', style: TextStyle(color: subtextColor, fontSize: 10)),
                            ],
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        // 5. Daily Challenge Placeholder Card
        _buildDailyChallengeCard(isDark, cardColor, textColor, subtextColor, emeraldAccent),
      ],
    );
  }

  Widget _buildMetricCard({
    required bool isDark,
    required Color cardColor,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.grey[200]!,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.15 : 0.03),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _buildDailyChallengeCard(
    bool isDark,
    Color cardColor,
    Color textColor,
    Color subtextColor,
    Color emeraldAccent,
  ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.amber.withValues(alpha: 0.3),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.amber.withValues(alpha: isDark ? 0.1 : 0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.amber.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.emoji_events_rounded, color: Colors.amber, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text('DAILY CHALLENGE', style: TextStyle(color: Colors.amber, fontSize: 10, fontWeight: FontWeight.bold)),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                      decoration: BoxDecoration(
                        color: emeraldAccent.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text('ACTIVE', style: TextStyle(color: emeraldAccent, fontSize: 9, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  'Drink 2.5L Water & Log 3 Meals Today',
                  style: TextStyle(color: textColor, fontSize: 13, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 2),
                Text('Reward: +50 NutriPoints', style: TextStyle(color: subtextColor, fontSize: 11)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Map<String, String> _getNextUpcomingReminder() {
    if (!reminderController.masterEnabled) {
      return {'title': 'Reminders Off', 'time': 'Master Switch Paused'};
    }

    final activeReminders = reminderController.reminders.where((r) => r.enabled).toList();
    if (activeReminders.isEmpty) {
      return {'title': 'No Active Reminders', 'time': 'Enable in Reminder Center'};
    }

    final first = activeReminders.first;
    return {
      'title': '${first.categoryName} Reminder',
      'time': '${first.time} (${first.repeatScheduleText})',
    };
  }

  List<Map<String, dynamic>> _getTodaySchedule() {
    return [
      {'title': 'Breakfast', 'time': '08:00 AM', 'icon': Icons.restaurant_rounded, 'isNext': false},
      {'title': 'Water Refill', 'time': '11:00 AM', 'icon': Icons.water_drop_rounded, 'isNext': true},
      {'title': 'Lunch', 'time': '01:00 PM', 'icon': Icons.restaurant_rounded, 'isNext': false},
      {'title': 'Workout', 'time': '05:30 PM', 'icon': Icons.fitness_center_rounded, 'isNext': false},
      {'title': 'Dinner', 'time': '07:30 PM', 'icon': Icons.restaurant_rounded, 'isNext': false},
      {'title': 'Habit Summary', 'time': '08:00 PM', 'icon': Icons.assessment_rounded, 'isNext': false},
    ];
  }
}
