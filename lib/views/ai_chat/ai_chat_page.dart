import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../app/routes/app_routes.dart';
import '../../widgets/app_bottom_nav_bar.dart';
import '../../app/theme/app_colors.dart';
import '../../controllers/ai_coach_controller.dart';
import '../../controllers/dashboard_controller.dart';
import '../../services/ai/ai_meal_planner_service.dart';
import 'widgets/personalized_greeting_widget.dart';
import 'widgets/ask_ai_search_bar.dart';
import 'widgets/today_nutrition_analysis_card.dart';
import 'widgets/smart_recommendations_section.dart';
import 'widgets/quick_questions_section.dart';
import 'widgets/chat_history_section.dart';

class AIChatPage extends StatefulWidget {
  const AIChatPage({super.key});

  @override
  State<AIChatPage> createState() => _AIChatPageState();
}

class _AIChatPageState extends State<AIChatPage> with TickerProviderStateMixin {
  late final AICoachController _controller;
  final ScrollController _scrollController = ScrollController();
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AICoachController();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnimation = CurvedAnimation(parent: _fadeController, curve: Curves.easeIn);
    _controller.addListener(() {
      if (!_controller.isLoading && mounted) {
        _fadeController.forward();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  void _handleAskAISubmit(String text) {
    if (text.trim().isEmpty) return;
    context.push('${AppRoutes.aiChatConversation}?prompt=${Uri.encodeComponent(text)}');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        if (_controller.isLoading) {
          return Scaffold(
            backgroundColor: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ShaderMask(
                    shaderCallback: (bounds) => const LinearGradient(
                      colors: [Color(0xFF6366F1), Color(0xFFA855F7)],
                    ).createShader(bounds),
                    child: const Icon(Icons.psychology_rounded, color: Colors.white, size: 52),
                  ),
                  const SizedBox(height: 20),
                  const Text('Loading AI Coach...', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 12),
                  const CircularProgressIndicator(color: Color(0xFF6366F1)),
                ],
              ),
            ),
            bottomNavigationBar: const AppBottomNavBar(currentPath: '/ai-chat'),
          );
        }

        final report = _controller.nutritionReport;

        return Scaffold(
          backgroundColor: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
          appBar: AppBar(
            elevation: 0,
            backgroundColor: Colors.transparent,
            title: Row(
              children: [
                ShaderMask(
                  shaderCallback: (bounds) => const LinearGradient(
                    colors: [Color(0xFF6366F1), Color(0xFFA855F7)],
                  ).createShader(bounds),
                  child: const Icon(Icons.psychology_rounded, color: Colors.white, size: 28),
                ),
                const SizedBox(width: 10),
                Text(
                  'AI Nutrition Coach',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.settings_rounded),
                onPressed: () => context.push(AppRoutes.aiSettings),
                tooltip: 'AI Settings',
              ),
            ],
          ),
          body: FadeTransition(
            opacity: _fadeAnimation,
            child: RefreshIndicator(
              color: const Color(0xFF6366F1),
              onRefresh: () async {
                dashboardController.init(dashboardController.currentUid ?? '');
              },
              child: SingleChildScrollView(
                controller: _scrollController,
                physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // SECTION 1: Personalized Greeting — fully dynamic
                    PersonalizedGreetingWidget(
                      userName: _controller.userName,
                      userGoal: _controller.userGoal,
                      caloriesLeft: (_controller.targetCalories - _controller.consumedCalories).clamp(0, 9999).round(),
                    ),
                    const SizedBox(height: 20),

                    // SECTION 2: Ask AI Search Bar
                    AskAISearchBar(
                      initialValue: _controller.activeQuery,
                      onSubmit: _handleAskAISubmit,
                    ),
                    const SizedBox(height: 24),

                    // SECTION 3: Today's Nutrition Analysis — 100% dynamic
                    if (report != null)
                      TodayNutritionAnalysisCard(
                        consumedCalories: _controller.consumedCalories,
                        targetCalories: _controller.targetCalories,
                        proteinGrams: _controller.consumedProtein,
                        carbsGrams: _controller.consumedCarbs,
                        fatGrams: _controller.consumedFat,
                        healthScore: report.healthScore,
                        aiObservation: report.summaryNarrative,
                      ),
                    if (report != null) const SizedBox(height: 24),

                    // SECTION 4: Meal Plan Preview — dynamic slots
                    if (_controller.todayMealSlots.isNotEmpty)
                      _DynamicMealPlanPreviewCard(
                        slots: _controller.todayMealSlots,
                        onViewFullPlan: () => context.push(AppRoutes.aiMealPlanner),
                      ),
                    if (_controller.todayMealSlots.isNotEmpty) const SizedBox(height: 24),

                    // SECTION 5: Smart Recommendations — fully dynamic
                    if (_controller.recommendations.isNotEmpty)
                      SmartRecommendationsSection(
                        recommendations: _controller.recommendations,
                      ),
                    if (_controller.recommendations.isNotEmpty) const SizedBox(height: 24),

                    // SECTION 6: Quick Questions — dynamic to user state
                    QuickQuestionsSection(
                      questions: _controller.quickQuestions,
                      onSelectQuestion: (question) {
                        _controller.setActiveQuery(question);
                        _handleAskAISubmit(question);
                      },
                    ),
                    const SizedBox(height: 24),

                    // SECTION 7: Chat History — real Firestore threads
                    if (_controller.chatHistory.isNotEmpty)
                      ChatHistorySection(
                        threads: _controller.chatHistory,
                        onSelectThread: (thread) {
                          context.push('${AppRoutes.aiChatConversation}?prompt=${Uri.encodeComponent(thread.userMessage)}');
                        },
                      ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
          ),
          bottomNavigationBar: const AppBottomNavBar(currentPath: '/ai-chat'),
        );
      },
    );
  }
}

// ── Dynamic Meal Plan Preview Card ──────────────────────────────────────────
class _DynamicMealPlanPreviewCard extends StatelessWidget {
  final List<GeneratedMealSlot> slots;
  final VoidCallback onViewFullPlan;

  const _DynamicMealPlanPreviewCard({
    required this.slots,
    required this.onViewFullPlan,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : AppColors.cardLight,
        borderRadius: BorderRadius.circular(24),
        boxShadow: isDark ? AppColors.shadowDark : AppColors.shadowLight,
        border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF6366F1).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.restaurant_menu_rounded, color: Color(0xFF6366F1), size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  "Today's Meal Plan",
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                  ),
                ),
              ),
              TextButton(
                onPressed: onViewFullPlan,
                child: const Text('View All', style: TextStyle(color: Color(0xFF6366F1), fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...slots.take(3).map((slot) => _MealSlotRow(slot: slot, isDark: isDark)),
        ],
      ),
    );
  }
}

class _MealSlotRow extends StatelessWidget {
  final GeneratedMealSlot slot;
  final bool isDark;

  const _MealSlotRow({required this.slot, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Text(slot.imageEmoji, style: const TextStyle(fontSize: 22)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  slot.slotName,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                    letterSpacing: 0.5,
                  ),
                ),
                Text(
                  slot.title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: const Color(0xFF6366F1).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '${slot.calories.round()} kcal',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: Color(0xFF6366F1),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
