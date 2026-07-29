import 'package:flutter/material.dart';
import '../../models/food_log.dart';
import 'widgets/ai_meal_rating_dialog.dart';
import '../../app/theme/app_colors.dart';
import '../../controllers/auth_controller.dart';
import '../../models/ai_user_context.dart';
import '../../services/ai/ai_meal_planner_service.dart';
import '../../services/ai/user_context_builder_service.dart';

class AIMealPlannerPage extends StatefulWidget {
  const AIMealPlannerPage({super.key});

  @override
  State<AIMealPlannerPage> createState() => _AIMealPlannerPageState();
}

class _AIMealPlannerPageState extends State<AIMealPlannerPage> {
  final AIMealPlannerService _plannerService = AIMealPlannerService();
  final UserContextBuilderService _contextBuilder = UserContextBuilderService();

  AIUserContext? _userContext;
  GeneratedMealPlan? _currentPlan;
  bool _isLoading = true;
  int _variationSeed = 0;

  @override
  void initState() {
    super.initState();
    _loadAndGeneratePlan();
  }

  Future<void> _loadAndGeneratePlan() async {
    setState(() {
      _isLoading = true;
    });

    final context = await _contextBuilder.buildContext();
    final plan = await _plannerService.generateMealPlan(context, seedVariation: _variationSeed);

    if (mounted) {
      setState(() {
        _userContext = context;
        _currentPlan = plan;
        _isLoading = false;
      });
    }
  }

  Future<void> _handleRegenerate() async {
    setState(() {
      _variationSeed++;
      _isLoading = true;
    });
    await _loadAndGeneratePlan();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              Icon(Icons.refresh_rounded, color: Colors.white, size: 18),
              SizedBox(width: 8),
              Text('Regenerated personalized meal plan variations!'),
            ],
          ),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _handleSavePlan() async {
    final uid = authController.user?.uid;
    final plan = _currentPlan;
    if (plan == null) return;

    if (uid != null) {
      await _plannerService.saveMealPlan(uid, plan);
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              Icon(Icons.bookmark_added_rounded, color: Colors.white, size: 18),
              SizedBox(width: 8),
              Text('Meal plan saved to your profile!'),
            ],
          ),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _handleLogSingleMeal(GeneratedMealSlot slot) async {
    final uid = authController.user?.uid;

    final log = FoodLog(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: slot.title,
      foodId: 'ai_${slot.slotName.toLowerCase()}',
      servingSize: 100.0,
      quantity: 1.0,
      calories: slot.calories,
      protein: slot.protein,
      carbs: slot.carbs,
      fat: slot.fat,
      fiber: slot.fiber,
      mealType: slot.slotName,
      timestamp: DateTime.now(),
      imageUrl: '',
    );

    if (uid != null) {
      await _plannerService.addMealToJournal(uid, slot);
    }

    if (mounted) {
      AIMealRatingDialog.show(context, log);
    }
  }

  Future<void> _handleLogAllMeals() async {
    final uid = authController.user?.uid;
    final plan = _currentPlan;
    if (plan == null) return;

    if (uid != null) {
      for (final slot in plan.slots) {
        await _plannerService.addMealToJournal(uid, slot);
      }
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              Icon(Icons.restaurant_rounded, color: Colors.white, size: 18),
              SizedBox(width: 8),
              Text('All 4 meals added to today’s Food Log!'),
            ],
          ),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final ctx = _userContext;
    final plan = _currentPlan;

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        title: Text(
          'Personalized AI Meal Planner',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.bookmark_add_rounded, color: AppColors.primaryGreen),
            tooltip: 'Save Meal Plan',
            onPressed: _handleSavePlan,
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: AppColors.info),
            tooltip: 'Regenerate Plan',
            onPressed: _handleRegenerate,
          ),
        ],
      ),
      body: _isLoading || ctx == null || plan == null
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: AppColors.primaryGreen),
                  SizedBox(height: 16),
                  Text(
                    'Generating custom meal plan based on your profile...',
                    style: TextStyle(fontSize: 13, color: AppColors.textSecondaryLight),
                  ),
                ],
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Parameters Overview Header Card
                  Container(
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
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.primaryGreen.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.tune_rounded,
                                color: AppColors.primaryGreen,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Plan Parameters Overview',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppColors.orange.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                ctx.goal,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.orange,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            _buildParamChip('Calories: ${ctx.targetCalories.round()} kcal', AppColors.info, isDark),
                            _buildParamChip('Protein Target: ${plan.targetProtein.round()}g', AppColors.primaryGreen, isDark),
                            _buildParamChip('Preferences: ${ctx.foodPreferences.join(", ")}', Colors.purple, isDark),
                            _buildParamChip('Allergies: ${ctx.allergies.join(", ")}', AppColors.red, isDark),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Total Daily Macro Summary
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Daily Nutrition Totals',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${plan.totalCalories.round()} / ${ctx.targetCalories.round()} kcal',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryGreen,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // 4 Meal Slot Cards
                  ...plan.slots.map((slot) => _buildMealSlotCard(slot, isDark)),

                  const SizedBox(height: 20),

                  // Action Buttons
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _handleRegenerate,
                          icon: const Icon(Icons.refresh_rounded, size: 18),
                          label: const Text('Regenerate Plan'),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _handleLogAllMeals,
                          icon: const Icon(Icons.add_task_rounded, size: 18, color: Colors.white),
                          label: const Text('Log All Meals', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryGreen,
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

  Widget _buildMealSlotCard(GeneratedMealSlot slot, bool isDark) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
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
              Row(
                children: [
                  Text(
                    slot.imageEmoji,
                    style: const TextStyle(fontSize: 24),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    slot.slotName,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.orange.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${slot.calories.round()} kcal',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.orange,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            slot.title,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
            ),
          ),
          const SizedBox(height: 10),

          // Macros Row
          Row(
            children: [
              _buildMacroBadge('Protein', '${slot.protein.round()}g', AppColors.primaryGreen, isDark),
              const SizedBox(width: 8),
              _buildMacroBadge('Carbs', '${slot.carbs.round()}g', AppColors.orange, isDark),
              const SizedBox(width: 8),
              _buildMacroBadge('Fat', '${slot.fat.round()}g', AppColors.info, isDark),
            ],
          ),
          const SizedBox(height: 12),

          // Ingredients List
          Text(
            'Ingredients: ${slot.ingredients.join(", ")}',
            style: TextStyle(
              fontSize: 12,
              height: 1.3,
              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
            ),
          ),
          const SizedBox(height: 14),

          // Direct Log Button
          Align(
            alignment: Alignment.centerRight,
            child: InkWell(
              onTap: () => _handleLogSingleMeal(slot),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.primaryGreen.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.primaryGreen.withValues(alpha: 0.3)),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.add_rounded, size: 16, color: AppColors.primaryGreen),
                    SizedBox(width: 4),
                    Text(
                      'Add to Meal Log',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryGreen,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildParamChip(String label, Color color, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }

  Widget _buildMacroBadge(String label, String value, Color color, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '$label: $value',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }
}
