import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../controllers/habit_tracker_controller.dart';
import '../../models/habit_tracker_model.dart';
import '../../widgets/animated_habit_toggle.dart';

class HabitTrackerPage extends StatefulWidget {
  const HabitTrackerPage({super.key});

  @override
  State<HabitTrackerPage> createState() => _HabitTrackerPageState();
}

class _HabitTrackerPageState extends State<HabitTrackerPage> {
  int _selectedViewIndex = 0; // 0: Daily, 1: Weekly, 2: Monthly

  @override
  void initState() {
    super.initState();
    habitTrackerController.init();
    habitTrackerController.addListener(_onControllerUpdate);
  }

  @override
  void dispose() {
    habitTrackerController.removeListener(_onControllerUpdate);
    super.dispose();
  }

  void _onControllerUpdate() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final backgroundColor = isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);
    final cardColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final subtextColor = isDark ? Colors.grey[400]! : const Color(0xFF64748B);
    const emeraldAccent = Color(0xFF10B981);

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: backgroundColor,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: textColor, size: 20),
          onPressed: () => context.pop(),
        ),
        title: Text(
          'Habit Tracker',
          style: TextStyle(
            color: textColor,
            fontSize: 20,
            fontWeight: FontWeight.bold,
            letterSpacing: -0.5,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(Icons.refresh_rounded, color: textColor),
            onPressed: () => habitTrackerController.init(),
          ),
        ],
      ),
      body: habitTrackerController.isLoading
          ? const Center(child: CircularProgressIndicator(color: emeraldAccent))
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Monthly Calendar Navigation Banner
                  GestureDetector(
                    onTap: () => context.push('/habits/calendar'),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF3B82F6), Color(0xFF1D4ED8)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF3B82F6).withValues(alpha: 0.3),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.calendar_month_rounded, color: Colors.white, size: 22),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Monthly Habit Calendar View',
                                  style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'Interactive grid of day indicators & summary modals',
                                  style: TextStyle(color: Colors.white70, fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white, size: 16),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Daily Habit Score Navigation Banner
                  GestureDetector(
                    onTap: () => context.push('/habits/score'),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF10B981), Color(0xFF059669)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF10B981).withValues(alpha: 0.3),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.score_rounded, color: Colors.white, size: 22),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Daily Habit Score out of 100',
                                  style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'Circular progress & 5 x 20 pts breakdown',
                                  style: TextStyle(color: Colors.white70, fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white, size: 16),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Overall Progress Summaries (Daily, Weekly, Monthly)
                  _buildCompletionOverview(isDark, cardColor, textColor, subtextColor),
                  const SizedBox(height: 14),

                  // Streak Engine Navigation Banner
                  GestureDetector(
                    onTap: () => context.push('/habits/streaks'),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF8B5CF6), Color(0xFF6D28D9)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF8B5CF6).withValues(alpha: 0.3),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.local_fire_department_rounded, color: Colors.amber, size: 22),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Habit Streak Engine',
                                  style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'View Current vs Longest streaks & auto-reset rules',
                                  style: TextStyle(color: Colors.white70, fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white, size: 16),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // View Selector Segment (Daily / Weekly / Monthly)
                  _buildViewSelector(isDark, cardColor, textColor, emeraldAccent),
                  const SizedBox(height: 20),

                  // Section Title
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _selectedViewIndex == 0
                            ? 'Daily Habits'
                            : (_selectedViewIndex == 1 ? 'Weekly Habits Progress' : 'Monthly Habits Progress'),
                        style: TextStyle(
                          color: textColor,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${habitTrackerController.completedTodayCount} / ${habitTrackerController.totalHabitsCount} Done Today',
                        style: const TextStyle(
                          color: emeraldAccent,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // 6 Tracked Habit Cards
                  ...habitTrackerController.habits.map((habit) {
                    return _buildHabitCard(
                      context: context,
                      habit: habit,
                      isDark: isDark,
                      cardColor: cardColor,
                      textColor: textColor,
                      subtextColor: subtextColor,
                    );
                  }),
                ],
              ),
            ),
    );
  }

  Widget _buildCompletionOverview(
    bool isDark,
    Color cardColor,
    Color textColor,
    Color subtextColor,
  ) {
    final dailyPct = (habitTrackerController.dailyCompletionPercent * 100).round();
    final weeklyPct = (habitTrackerController.weeklyCompletionPercent * 100).round();
    final monthlyPct = (habitTrackerController.monthlyCompletionPercent * 100).round();

    return Row(
      children: [
        _buildOverviewCard(
          title: 'Daily',
          subtitle: '${habitTrackerController.completedTodayCount}/${habitTrackerController.totalHabitsCount}',
          percent: dailyPct,
          color: const Color(0xFF10B981),
          isDark: isDark,
          cardColor: cardColor,
          textColor: textColor,
          subtextColor: subtextColor,
        ),
        const SizedBox(width: 8),
        _buildOverviewCard(
          title: 'Weekly',
          subtitle: '$weeklyPct% target',
          percent: weeklyPct,
          color: const Color(0xFF3B82F6),
          isDark: isDark,
          cardColor: cardColor,
          textColor: textColor,
          subtextColor: subtextColor,
        ),
        const SizedBox(width: 8),
        _buildOverviewCard(
          title: 'Monthly',
          subtitle: '$monthlyPct% target',
          percent: monthlyPct,
          color: const Color(0xFF8B5CF6),
          isDark: isDark,
          cardColor: cardColor,
          textColor: textColor,
          subtextColor: subtextColor,
        ),
      ],
    );
  }

  Widget _buildOverviewCard({
    required String title,
    required String subtitle,
    required int percent,
    required Color color,
    required bool isDark,
    required Color cardColor,
    required Color textColor,
    required Color subtextColor,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: color.withValues(alpha: 0.25),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.15 : 0.03),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          children: [
            Text(
              title,
              style: TextStyle(
                color: subtextColor,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '$percent%',
              style: TextStyle(
                color: color,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(
                color: textColor,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildViewSelector(
    bool isDark,
    Color cardColor,
    Color textColor,
    Color emeraldAccent,
  ) {
    final views = ['Daily Completion', 'Weekly Completion', 'Monthly Completion'];

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.grey[200]!,
        ),
      ),
      child: Row(
        children: views.asMap().entries.map((entry) {
          final index = entry.key;
          final title = entry.value;
          final isSelected = _selectedViewIndex == index;

          return Expanded(
            child: GestureDetector(
              onTap: () {
                setState(() {
                  _selectedViewIndex = index;
                });
              },
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected ? emeraldAccent : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(
                  child: Text(
                    title,
                    style: TextStyle(
                      color: isSelected ? Colors.white : textColor,
                      fontSize: 11,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildHabitCard({
    required BuildContext context,
    required HabitTrackerItem habit,
    required bool isDark,
    required Color cardColor,
    required Color textColor,
    required Color subtextColor,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: habit.isCompletedToday
              ? habit.color.withValues(alpha: 0.3)
              : (isDark ? Colors.white.withValues(alpha: 0.05) : Colors.grey[200]!),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.15 : 0.03),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: habit.color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  habit.icon,
                  color: habit.color,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      habit.title,
                      style: TextStyle(
                        color: textColor,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _getHabitSubtitle(habit),
                      style: TextStyle(
                        color: subtextColor,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),

              // Smooth Animated Habit Toggle
              AnimatedHabitToggle(
                isCompleted: habit.isCompletedToday,
                activeColor: habit.color,
                size: 32,
                onToggle: (_) => habitTrackerController.toggleHabitToday(habit.type),
              ),
            ],
          ),

          const SizedBox(height: 12),
          // Progress Bar depending on selected view
          _buildProgressIndicatorForView(habit, isDark, habit.color),
        ],
      ),
    );
  }

  String _getHabitSubtitle(HabitTrackerItem habit) {
    if (_selectedViewIndex == 0) {
      return habit.isCompletedToday ? 'Completed today 🎉' : 'Tap checkmark when completed';
    } else if (_selectedViewIndex == 1) {
      return '${habit.weeklyCount} of 7 days completed this week';
    } else {
      return '${habit.monthlyCount} of 30 days completed this month';
    }
  }

  Widget _buildProgressIndicatorForView(
    HabitTrackerItem habit,
    bool isDark,
    Color accentColor,
  ) {
    double progress = 0.0;
    String label = '';

    if (_selectedViewIndex == 0) {
      progress = habit.dailyPercent;
      label = habit.isCompletedToday ? '100% Daily Target' : '0% Completed Today';
    } else if (_selectedViewIndex == 1) {
      progress = habit.weeklyPercent;
      label = '${(progress * 100).round()}% Weekly Goal (${habit.weeklyCount}/7 days)';
    } else {
      progress = habit.monthlyPercent;
      label = '${(progress * 100).round()}% Monthly Goal (${habit.monthlyCount}/30 days)';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: TextStyle(
                color: accentColor,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              '${(progress * 100).round()}%',
              style: TextStyle(
                color: accentColor,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: progress,
            backgroundColor: isDark ? Colors.white10 : Colors.grey[200],
            valueColor: AlwaysStoppedAnimation<Color>(accentColor),
            minHeight: 6,
          ),
        ),
      ],
    );
  }
}
