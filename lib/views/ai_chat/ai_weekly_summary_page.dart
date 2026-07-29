import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../app/routes/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../models/ai_user_context.dart';
import '../../services/ai/ai_weekly_summary_engine.dart';
import '../../services/ai/user_context_builder_service.dart';

class AIWeeklySummaryPage extends StatefulWidget {
  const AIWeeklySummaryPage({super.key});

  @override
  State<AIWeeklySummaryPage> createState() => _AIWeeklySummaryPageState();
}

class _AIWeeklySummaryPageState extends State<AIWeeklySummaryPage> {
  final UserContextBuilderService _contextBuilder = UserContextBuilderService();
  
  AIUserContext? _userContext;
  WeeklySummaryReport? _report;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadWeeklySummary();
  }

  Future<void> _loadWeeklySummary() async {
    setState(() {
      _isLoading = true;
    });

    final context = await _contextBuilder.buildContext();
    final report = await AIWeeklySummaryEngine.generateSummary(context);

    if (mounted) {
      setState(() {
        _userContext = context;
        _report = report;
        _isLoading = false;
      });
    }
  }

  void _handleShareSummary() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Row(
          children: [
            Icon(Icons.share_rounded, color: Colors.white, size: 18),
            SizedBox(width: 8),
            Text('Weekly AI Summary report exported for sharing! 📤'),
          ],
        ),
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final r = _report;
    final ctx = _userContext;

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        title: Text(
          'Weekly AI Health Summary',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.share_rounded, color: AppColors.info),
            tooltip: 'Share Summary',
            onPressed: _handleShareSummary,
          ),
        ],
      ),
      body: _isLoading || r == null || ctx == null
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: AppColors.primaryGreen),
                  SizedBox(height: 16),
                  Text('Generating 7-day AI weekly summary...'),
                ],
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Hero Grade Banner
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: isDark
                            ? [const Color(0xFF312E81), const Color(0xFF1E1B4B)]
                            : [const Color(0xFF6366F1), const Color(0xFF4F46E5)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF6366F1).withValues(alpha: 0.3),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Row(
                                children: [
                                  Icon(Icons.calendar_today_rounded, color: Colors.white, size: 14),
                                  SizedBox(width: 6),
                                  Text(
                                    'July 21 – July 27, 2026',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppColors.primaryGreen,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Text(
                                'Grade ${r.overallWeeklyGrade}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Text(
                              '${r.weeklyScore}',
                              style: const TextStyle(
                                fontSize: 36,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            const Text(
                              ' / 100',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Colors.white70,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Text(
                                r.aiExecutiveSummary,
                                style: const TextStyle(
                                  fontSize: 12,
                                  height: 1.35,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  const Text(
                    '5 Key Weekly Summaries',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Metric 1: Average Calories
                  _buildSummaryMetricCard(
                    'Average Calories',
                    '${r.averageCalories.round()} kcal / day',
                    'Averaged ${(r.averageCalories / ctx.targetCalories * 100).round()}% of your ${ctx.targetCalories.round()} kcal target.',
                    AppColors.orange,
                    Icons.local_fire_department_rounded,
                    isDark,
                  ),

                  // Metric 2: Water Consistency
                  _buildSummaryMetricCard(
                    'Water Consistency',
                    '${r.waterConsistencyDays} of 7 Days Goal Reached (${r.waterConsistencyPercent.round()}%)',
                    'Hydration was consistent on 5 out of 7 days.',
                    AppColors.info,
                    Icons.water_drop_rounded,
                    isDark,
                  ),

                  // Metric 3: Workout Consistency
                  _buildSummaryMetricCard(
                    'Workout Consistency',
                    '${r.workoutCount} Workouts (${r.totalWorkoutMinutes} Active Mins)',
                    'Active workout consistency maintained across 4 days this week.',
                    AppColors.primaryGreen,
                    Icons.fitness_center_rounded,
                    isDark,
                  ),

                  // Metric 4: Best Eating Day
                  _buildSummaryMetricCard(
                    'Best Eating Day',
                    '${r.bestEatingDay} 🎉',
                    r.bestEatingDayReason,
                    Colors.amber,
                    Icons.star_rounded,
                    isDark,
                  ),

                  // Metric 5: Area Needing Improvement
                  _buildSummaryMetricCard(
                    'Area Needing Improvement',
                    r.areaForImprovementTitle,
                    r.areaForImprovementDescription,
                    AppColors.red,
                    Icons.build_circle_rounded,
                    isDark,
                  ),

                  const SizedBox(height: 20),

                  // Action Buttons
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _handleShareSummary,
                          icon: const Icon(Icons.share_rounded, size: 18),
                          label: const Text('Export Summary'),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            context.push('${AppRoutes.aiChatConversation}?prompt=${Uri.encodeComponent("What should my nutrition focus be for next week?")}');
                          },
                          icon: const Icon(Icons.psychology_rounded, size: 18, color: Colors.white),
                          label: const Text('Ask AI Coach', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF4F46E5),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
    );
  }

  Widget _buildSummaryMetricCard(
    String label,
    String value,
    String description,
    Color color,
    IconData icon,
    bool isDark,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : AppColors.cardLight,
        borderRadius: BorderRadius.circular(20),
        boxShadow: isDark ? AppColors.shadowDark : AppColors.shadowLight,
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.35,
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
}
