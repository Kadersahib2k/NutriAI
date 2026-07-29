import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../controllers/dashboard_controller.dart';
import '../../../services/ai/ai_nutrition_analysis_engine.dart';
import '../../../services/ai/ai_smart_recommendation_engine.dart';
import '../../../services/ai/user_context_builder_service.dart';

class AIDashboardSummaryWidget extends StatefulWidget {
  const AIDashboardSummaryWidget({super.key});

  @override
  State<AIDashboardSummaryWidget> createState() => _AIDashboardSummaryWidgetState();
}

class _AIDashboardSummaryWidgetState extends State<AIDashboardSummaryWidget> {
  final UserContextBuilderService _contextBuilder = UserContextBuilderService();
  
  NutritionHealthReport? _report;
  List<SmartRecommendationItem> _recommendations = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAIDashboardData();
    dashboardController.addListener(_onDashboardUpdated);
  }

  @override
  void dispose() {
    dashboardController.removeListener(_onDashboardUpdated);
    super.dispose();
  }

  void _onDashboardUpdated() {
    _loadAIDashboardData();
  }

  Future<void> _loadAIDashboardData() async {
    final context = await _contextBuilder.buildContext();
    final report = AINutritionAnalysisEngine.analyzeTodayNutrition(userContext: context);
    final recs = AISmartRecommendationEngine.generateRecommendations(context);

    if (mounted) {
      setState(() {
        _report = report;
        _recommendations = recs;
        _isLoading = false;
      });
    }
  }

  String _getAITipOfDay() {
    final goal = dashboardController.userGoal;
    if (goal.contains('Weight Loss')) {
      return 'Drinking 300ml water 15 minutes before meals improves digestion and controls calorie intake for weight loss.';
    } else if (goal.contains('Muscle Gain')) {
      return 'Eating protein within 45 minutes after workouts accelerates muscle protein synthesis and recovery.';
    } else if (goal.contains('Hydration')) {
      return 'Maintain consistent hydration throughout the day to support energy levels and physical performance.';
    }
    
    final tips = [
      'Pairing high-protein foods with complex carbs stabilizes blood sugar for steady energy.',
      'A 15-minute walk after dinner lowers post-meal glucose spikes by up to 24%.',
      'Aim for at least 25g of dietary fiber daily to support gut microbiome diversity.',
    ];
    return tips[DateTime.now().day % tips.length];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final r = _report;
    final rec = _recommendations.isNotEmpty ? _recommendations.first : null;

    if (_isLoading || r == null) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. AI Tip of the Day Card
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isDark
                  ? [const Color(0xFF1E1B4B), const Color(0xFF312E81)]
                  : [const Color(0xFFEEF2FF), const Color(0xFFE0E7FF)],
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: isDark ? AppColors.shadowDark : AppColors.shadowLight,
            border: Border.all(color: const Color(0xFF6366F1).withValues(alpha: 0.3)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF6366F1).withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.tips_and_updates_rounded, color: Color(0xFF6366F1), size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'AI Tip of the Day',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF4F46E5),
                          ),
                        ),
                        InkWell(
                          onTap: () {
                            context.push('${AppRoutes.aiChatConversation}?prompt=${Uri.encodeComponent(_getAITipOfDay())}');
                          },
                          child: const Text(
                            'Ask AI 💬',
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF4F46E5)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _getAITipOfDay(),
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.35,
                        color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // 2. Nutrition Score (Live Ring Gauge Card)
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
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
            children: [
              // Score ring
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primaryGreen.withValues(alpha: 0.12),
                  border: Border.all(color: AppColors.primaryGreen, width: 3),
                ),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '${r.healthScore}',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryGreen,
                        ),
                      ),
                      const Text(
                        '/ 100',
                        style: TextStyle(fontSize: 9, fontWeight: FontWeight.w600, color: AppColors.primaryGreen),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Today Nutrition Score',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                        ),
                        InkWell(
                          onTap: () => context.push(AppRoutes.aiNutritionAnalysis),
                          child: const Text(
                            'Analysis ➔',
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.primaryGreen),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      r.summaryTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${r.totalCalories.round()} kcal logged • ${r.totalProtein.round()}g protein',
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
        ),

        // 3. Meal Plan Summary Snapshot Card
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? AppColors.cardDark : AppColors.cardLight,
            borderRadius: BorderRadius.circular(20),
            boxShadow: isDark ? AppColors.shadowDark : AppColors.shadowLight,
            border: Border.all(
              color: isDark ? AppColors.borderDark : AppColors.borderLight,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.restaurant_menu_rounded, color: AppColors.orange, size: 20),
                      SizedBox(width: 8),
                      Text(
                        'AI Meal Plan Summary',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  InkWell(
                    onTap: () => context.push(AppRoutes.aiMealPlanner),
                    child: const Text(
                      'Full Plan ➔',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.orange),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildMealSlotChip('🥑 Breakfast', '380 kcal', isDark),
                  _buildMealSlotChip('🥗 Lunch', '620 kcal', isDark),
                  _buildMealSlotChip('🥩 Dinner', '540 kcal', isDark),
                  _buildMealSlotChip('🫐 Snack', '180 kcal', isDark),
                ],
              ),
            ],
          ),
        ),

        // 4. Personalized Recommendation Card
        if (rec != null)
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? AppColors.cardDark : AppColors.cardLight,
              borderRadius: BorderRadius.circular(20),
              boxShadow: isDark ? AppColors.shadowDark : AppColors.shadowLight,
              border: Border.all(
                color: rec.accentColor.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: rec.accentColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(rec.icon, color: rec.accentColor, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        rec.title,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        rec.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: () {
                    context.push(AppRoutes.aiHealthySwaps);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: rec.accentColor,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: Text(
                    rec.actionLabel,
                    style: const TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildMealSlotChip(String label, String cals, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
          const SizedBox(height: 2),
          Text(
            cals,
            style: TextStyle(
              fontSize: 10,
              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
            ),
          ),
        ],
      ),
    );
  }
}
