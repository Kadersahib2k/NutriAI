import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import '../../controllers/habit_calendar_controller.dart';
import '../../models/habit_calendar_day_model.dart';

class HabitCalendarPage extends StatefulWidget {
  const HabitCalendarPage({super.key});

  @override
  State<HabitCalendarPage> createState() => _HabitCalendarPageState();
}

class _HabitCalendarPageState extends State<HabitCalendarPage> {
  final List<String> _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  void initState() {
    super.initState();
    habitCalendarController.init();
    habitCalendarController.addListener(_onControllerUpdate);
  }

  @override
  void dispose() {
    habitCalendarController.removeListener(_onControllerUpdate);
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

    final selectedMonth = habitCalendarController.selectedMonth;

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
          'Monthly Habit Calendar',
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
            onPressed: () => habitCalendarController.init(),
          ),
        ],
      ),
      body: habitCalendarController.isLoading
          ? const Center(child: CircularProgressIndicator(color: emeraldAccent))
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Month Navigator Card
                  _buildMonthHeaderCard(selectedMonth, isDark, cardColor, textColor, emeraldAccent),
                  const SizedBox(height: 16),

                  // Calendar Grid Card
                  _buildCalendarGridCard(selectedMonth, isDark, cardColor, textColor, subtextColor, emeraldAccent),
                  const SizedBox(height: 20),

                  // Legend Info Card
                  _buildLegendCard(isDark, cardColor, textColor, subtextColor),
                ],
              ),
            ),
    );
  }

  Widget _buildMonthHeaderCard(
    DateTime month,
    bool isDark,
    Color cardColor,
    Color textColor,
    Color emeraldAccent,
  ) {
    final monthName = _getMonthName(month.month);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.grey[200]!,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: Icon(Icons.chevron_left_rounded, color: textColor, size: 28),
            onPressed: () => habitCalendarController.changeMonth(-1),
          ),
          Row(
            children: [
              Icon(Icons.calendar_month_rounded, color: emeraldAccent, size: 22),
              const SizedBox(width: 8),
              Text(
                '$monthName ${month.year}',
                style: TextStyle(
                  color: textColor,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          IconButton(
            icon: Icon(Icons.chevron_right_rounded, color: textColor, size: 28),
            onPressed: () => habitCalendarController.changeMonth(1),
          ),
        ],
      ),
    );
  }

  Widget _buildCalendarGridCard(
    DateTime month,
    bool isDark,
    Color cardColor,
    Color textColor,
    Color subtextColor,
    Color emeraldAccent,
  ) {
    final firstDayOfMonth = DateTime(month.year, month.month, 1);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final int leadingEmptyDays = (firstDayOfMonth.weekday - 1) % 7; // Monday = 1 -> 0 empty

    final int totalGridItems = leadingEmptyDays + daysInMonth;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.grey[200]!,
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
          // Weekdays Label Row
          Row(
            children: _weekdays.map((day) {
              return Expanded(
                child: Center(
                  child: Text(
                    day,
                    style: TextStyle(
                      color: subtextColor,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 10),
          const Divider(height: 1, thickness: 0.5),
          const SizedBox(height: 10),

          // Days Grid
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: totalGridItems,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              childAspectRatio: 0.78,
              crossAxisSpacing: 4,
              mainAxisSpacing: 6,
            ),
            itemBuilder: (context, index) {
              if (index < leadingEmptyDays) {
                return const SizedBox();
              }

              final dayNum = index - leadingEmptyDays + 1;
              final date = DateTime(month.year, month.month, dayNum);
              final dayData = habitCalendarController.getDayData(date);
              final bool isToday = _isToday(date);

              return GestureDetector(
                onTap: () => _openDaySummaryModal(context, date, dayData),
                child: Container(
                  decoration: BoxDecoration(
                    color: isToday
                        ? emeraldAccent.withValues(alpha: 0.15)
                        : (isDark ? const Color(0xFF0F172A) : Colors.grey[100]),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isToday ? emeraldAccent : Colors.transparent,
                      width: 1.5,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      // Day Number
                      Text(
                        '$dayNum',
                        style: TextStyle(
                          color: isToday ? emeraldAccent : textColor,
                          fontSize: 12,
                          fontWeight: isToday ? FontWeight.bold : FontWeight.w600,
                        ),
                      ),

                      // Score Badge out of 100
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                        decoration: BoxDecoration(
                          color: _getScoreColor(dayData.habitScore).withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '${dayData.habitScore}',
                          style: TextStyle(
                            color: _getScoreColor(dayData.habitScore),
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),

                      // 4 Habit Dots (Meals, Water, Workout, Weight)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _buildDot(dayData.mealsLogged, const Color(0xFF10B981)),
                          _buildDot(dayData.waterGoalMet, const Color(0xFF3B82F6)),
                          _buildDot(dayData.workoutLogged, const Color(0xFFF97316)),
                          _buildDot(dayData.weightLogged, const Color(0xFF8B5CF6)),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildDot(bool active, Color color) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 1),
      width: 4,
      height: 4,
      decoration: BoxDecoration(
        color: active ? color : Colors.grey.withValues(alpha: 0.3),
        shape: BoxShape.circle,
      ),
    );
  }

  Widget _buildLegendCard(
    bool isDark,
    Color cardColor,
    Color textColor,
    Color subtextColor,
  ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.grey[200]!,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Habit Dot Indicators Legend', style: TextStyle(color: textColor, fontSize: 13, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildLegendItem('Meals', const Color(0xFF10B981), subtextColor),
              _buildLegendItem('Water', const Color(0xFF3B82F6), subtextColor),
              _buildLegendItem('Workout', const Color(0xFFF97316), subtextColor),
              _buildLegendItem('Weight', const Color(0xFF8B5CF6), subtextColor),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLegendItem(String label, Color color, Color subtextColor) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(color: subtextColor, fontSize: 11)),
      ],
    );
  }

  void _openDaySummaryModal(
    BuildContext context,
    DateTime date,
    HabitCalendarDay dayData,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dateStr = '${_getDayName(date.weekday)}, ${_getMonthName(date.month)} ${date.day}, ${date.year}';

    bool meals = dayData.mealsLogged;
    bool water = dayData.waterGoalMet;
    bool workout = dayData.workoutLogged;
    bool weight = dayData.weightLogged;
    bool ai = dayData.aiCoachUsed;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final int currentScore = (meals ? 20 : 0) +
                (water ? 20 : 0) +
                (workout ? 20 : 0) +
                (weight ? 20 : 0) +
                (ai ? 20 : 0);

            return Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        dateStr,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded, size: 20),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                  const Divider(),
                  const SizedBox(height: 12),

                  // Score Header Banner
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: _getScoreColor(currentScore).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: _getScoreColor(currentScore).withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Habit Completion Score', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                            const SizedBox(height: 2),
                            Text(
                              _getGradeText(currentScore),
                              style: TextStyle(
                                color: _getScoreColor(currentScore),
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          '$currentScore / 100',
                          style: TextStyle(
                            color: _getScoreColor(currentScore),
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  const Text('Tracked Day Items (Tap to edit):', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  const SizedBox(height: 8),

                  // 5 Detailed Day Habits
                  _buildDayModalItem('Meals Logged', meals, const Color(0xFF10B981), (val) {
                    setModalState(() => meals = val);
                  }),
                  _buildDayModalItem('Water Goal Completed', water, const Color(0xFF3B82F6), (val) {
                    setModalState(() => water = val);
                  }),
                  _buildDayModalItem('Workout Completed', workout, const Color(0xFFF97316), (val) {
                    setModalState(() => workout = val);
                  }),
                  _buildDayModalItem('Weight Logged', weight, const Color(0xFF8B5CF6), (val) {
                    setModalState(() => weight = val);
                  }),
                  _buildDayModalItem('AI Coach Used', ai, const Color(0xFF06B6D4), (val) {
                    setModalState(() => ai = val);
                  }),

                  const SizedBox(height: 20),

                  // Save Action
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        habitCalendarController.updateDayHabits(
                          date,
                          meals: meals,
                          water: water,
                          workout: workout,
                          weight: weight,
                          ai: ai,
                        );
                        Navigator.of(context).pop();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF10B981),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        elevation: 0,
                      ),
                      child: const Text('Save Day Summary', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildDayModalItem(
    String title,
    bool value,
    Color color,
    ValueChanged<bool> onChanged,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: value ? color.withValues(alpha: 0.1) : Colors.grey.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(
                value ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                color: value ? color : Colors.grey,
                size: 18,
              ),
              const SizedBox(width: 10),
              Text(
                title,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: value ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ],
          ),
          Switch(
            value: value,
            activeColor: color,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Color _getScoreColor(int score) {
    if (score == 100) return const Color(0xFF10B981);
    if (score >= 80) return const Color(0xFF3B82F6);
    if (score >= 60) return const Color(0xFFF97316);
    return Colors.grey;
  }

  String _getGradeText(int score) {
    if (score == 100) return 'Perfect 💯';
    if (score >= 80) return 'Great Job 🌟';
    if (score >= 60) return 'Good Progress 👍';
    return 'Partial Day';
  }

  bool _isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year && date.month == now.month && date.day == now.day;
  }

  String _getMonthName(int month) {
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return months[month - 1];
  }

  String _getDayName(int weekday) {
    const days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    return days[weekday - 1];
  }
}
