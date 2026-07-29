import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import '../../controllers/daily_habit_score_controller.dart';
import '../../models/daily_habit_score_model.dart';
import '../../widgets/animated_habit_toggle.dart';

class DailyHabitScorePage extends StatefulWidget {
  const DailyHabitScorePage({super.key});

  @override
  State<DailyHabitScorePage> createState() => _DailyHabitScorePageState();
}

class _DailyHabitScorePageState extends State<DailyHabitScorePage> {
  @override
  void initState() {
    super.initState();
    dailyHabitScoreController.init();
    dailyHabitScoreController.addListener(_onControllerUpdate);
  }

  @override
  void dispose() {
    dailyHabitScoreController.removeListener(_onControllerUpdate);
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

    final scoreModel = dailyHabitScoreController.score;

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
          'Daily Habit Score',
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
            onPressed: () => dailyHabitScoreController.init(),
          ),
        ],
      ),
      body: dailyHabitScoreController.isLoading
          ? const Center(child: CircularProgressIndicator(color: emeraldAccent))
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Circular Progress Indicator Hero Card
                  _buildCircularScoreHero(scoreModel, isDark, cardColor, textColor, subtextColor),
                  const SizedBox(height: 24),

                  // Category Breakdown Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Score Breakdown (5 x 20 pts)',
                        style: TextStyle(
                          color: textColor,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Total: ${scoreModel.totalScore} / 100',
                        style: const TextStyle(
                          color: emeraldAccent,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // 5 Category Cards (20 pts each)
                  _buildCategoryScoreCard(
                    title: 'Meals Logged',
                    pts: scoreModel.mealsScore,
                    isCompleted: scoreModel.mealsLogged,
                    icon: Icons.restaurant_rounded,
                    color: const Color(0xFF10B981),
                    onToggle: () => dailyHabitScoreController.toggleCategory('meals'),
                    isDark: isDark,
                    cardColor: cardColor,
                    textColor: textColor,
                    subtextColor: subtextColor,
                  ),
                  _buildCategoryScoreCard(
                    title: 'Water Goal Completed',
                    pts: scoreModel.waterScore,
                    isCompleted: scoreModel.waterGoalMet,
                    icon: Icons.water_drop_rounded,
                    color: const Color(0xFF3B82F6),
                    onToggle: () => dailyHabitScoreController.toggleCategory('water'),
                    isDark: isDark,
                    cardColor: cardColor,
                    textColor: textColor,
                    subtextColor: subtextColor,
                  ),
                  _buildCategoryScoreCard(
                    title: 'Workout Completed',
                    pts: scoreModel.workoutScore,
                    isCompleted: scoreModel.workoutLogged,
                    icon: Icons.fitness_center_rounded,
                    color: const Color(0xFFF97316),
                    onToggle: () => dailyHabitScoreController.toggleCategory('workout'),
                    isDark: isDark,
                    cardColor: cardColor,
                    textColor: textColor,
                    subtextColor: subtextColor,
                  ),
                  _buildCategoryScoreCard(
                    title: 'Weight Logged',
                    pts: scoreModel.weightScore,
                    isCompleted: scoreModel.weightLogged,
                    icon: Icons.monitor_weight_rounded,
                    color: const Color(0xFF8B5CF6),
                    onToggle: () => dailyHabitScoreController.toggleCategory('weight'),
                    isDark: isDark,
                    cardColor: cardColor,
                    textColor: textColor,
                    subtextColor: subtextColor,
                  ),
                  _buildCategoryScoreCard(
                    title: 'AI Coach Used',
                    pts: scoreModel.aiCoachScore,
                    isCompleted: scoreModel.aiCoachUsed,
                    icon: Icons.auto_awesome_rounded,
                    color: const Color(0xFF06B6D4),
                    onToggle: () => dailyHabitScoreController.toggleCategory('aiCoach'),
                    isDark: isDark,
                    cardColor: cardColor,
                    textColor: textColor,
                    subtextColor: subtextColor,
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildCircularScoreHero(
    DailyHabitScoreModel model,
    bool isDark,
    Color cardColor,
    Color textColor,
    Color subtextColor,
  ) {
    const emeraldAccent = Color(0xFF10B981);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: emeraldAccent.withValues(alpha: 0.25),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Circular Progress Indicator Stack
          SizedBox(
            height: 160,
            width: 160,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  height: 160,
                  width: 160,
                  child: CircularProgressIndicator(
                    value: model.circularProgress,
                    strokeWidth: 14.0,
                    backgroundColor: isDark ? Colors.white10 : Colors.grey[200],
                    valueColor: const AlwaysStoppedAnimation<Color>(emeraldAccent),
                    strokeCap: StrokeCap.round,
                  ),
                ),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '${model.totalScore}',
                      style: TextStyle(
                        color: textColor,
                        fontSize: 42,
                        fontWeight: FontWeight.bold,
                        letterSpacing: -1,
                      ),
                    ),
                    Text(
                      '/ 100',
                      style: TextStyle(
                        color: subtextColor,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Grade Tag
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              color: emeraldAccent.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              model.scoreGrade,
              style: const TextStyle(
                color: emeraldAccent,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Each habit category contributes 20 points towards your daily score of 100.',
            style: TextStyle(color: subtextColor, fontSize: 11),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryScoreCard({
    required String title,
    required int pts,
    required bool isCompleted,
    required IconData icon,
    required Color color,
    required VoidCallback onToggle,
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
          color: isCompleted
              ? color.withValues(alpha: 0.3)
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
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: color,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isCompleted ? '20 / 20 points earned' : '0 / 20 points earned',
                  style: TextStyle(
                    color: isCompleted ? color : subtextColor,
                    fontSize: 12,
                    fontWeight: isCompleted ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ],
            ),
          ),

          // Score Badge & Checkmark Toggle
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isCompleted ? color.withValues(alpha: 0.15) : Colors.grey.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '+$pts pts',
                  style: TextStyle(
                    color: isCompleted ? color : Colors.grey,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              AnimatedHabitToggle(
                isCompleted: isCompleted,
                activeColor: color,
                size: 30,
                onToggle: (_) => onToggle(),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
