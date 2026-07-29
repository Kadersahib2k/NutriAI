import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../app/routes/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../controllers/auth_controller.dart';
import '../../models/ai_user_context.dart';
import '../../models/food_log.dart';
import '../../repositories/food_repository.dart';
import '../../services/ai/ai_healthy_swap_engine.dart';
import '../../services/ai/food_suggestion_engine.dart';
import '../../services/ai/user_context_builder_service.dart';

class AIHealthySwapsPage extends StatefulWidget {
  const AIHealthySwapsPage({super.key});

  @override
  State<AIHealthySwapsPage> createState() => _AIHealthySwapsPageState();
}

class _AIHealthySwapsPageState extends State<AIHealthySwapsPage> {
  final UserContextBuilderService _contextBuilder = UserContextBuilderService();
  final FoodRepository _foodRepository = FoodRepository();
  final TextEditingController _searchController = TextEditingController();

  AIUserContext? _userContext;
  List<FoodSwap> _displayedSwaps = [];
  bool _isLoading = true;
  String _selectedCategory = 'All';

  @override
  void initState() {
    super.initState();
    _loadSwaps();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadSwaps() async {
    setState(() {
      _isLoading = true;
    });

    final context = await _contextBuilder.buildContext();
    final swaps = AIHealthySwapEngine.getGoalTailoredSwaps(context);

    if (mounted) {
      setState(() {
        _userContext = context;
        _displayedSwaps = swaps;
        _isLoading = false;
      });
    }
  }

  void _filterSwaps(String query) {
    final ctx = _userContext;
    if (ctx == null) return;

    final results = AIHealthySwapEngine.searchSwaps(query, ctx);
    setState(() {
      if (_selectedCategory != 'All') {
        _displayedSwaps = results.where((s) => s.category == _selectedCategory).toList();
      } else {
        _displayedSwaps = results;
      }
    });
  }

  Future<void> _logReplacement(FoodSwapItem replacement) async {
    final uid = authController.user?.uid;
    if (uid != null) {
      final slot = FoodSuggestionEngine.inferDefaultMealSlot();
      final log = FoodLog(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: replacement.name,
        foodId: 'swap_${replacement.name.toLowerCase().replaceAll(' ', '_')}',
        servingSize: 100.0,
        quantity: 1.0,
        calories: replacement.calories,
        protein: replacement.protein,
        carbs: replacement.carbs,
        fat: replacement.fat,
        fiber: replacement.fiber,
        mealType: slot,
        timestamp: DateTime.now(),
        imageUrl: '',
      );

      await _foodRepository.addFoodLog(uid, log);
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
              const SizedBox(width: 8),
              Expanded(child: Text('${replacement.name} added to your Food Log!')),
            ],
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final ctx = _userContext;

    final categories = ['All', 'Grains & Carbs', 'Beverages', 'Proteins', 'Snacks', 'Sweets'];

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        title: Text(
          'Healthy Food Alternatives',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
          ),
        ),
      ),
      body: _isLoading || ctx == null
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: AppColors.primaryGreen),
                  SizedBox(height: 16),
                  Text('Loading personalized food swaps...'),
                ],
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Goal Header Banner
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: isDark
                            ? [const Color(0xFF1E1B4B), const Color(0xFF312E81)]
                            : [const Color(0xFFE8F8F0), const Color(0xFFD1FAE5)],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: isDark ? AppColors.shadowDark : AppColors.shadowLight,
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.primaryGreen.withValues(alpha: 0.2),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.swap_horizontal_circle_rounded,
                            color: AppColors.primaryGreen,
                            size: 26,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    'Goal-Optimized Swaps',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                      color: isDark ? Colors.white : AppColors.textPrimaryLight,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: AppColors.primaryGreen,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      ctx.goal,
                                      style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Smart replacements calculated to cut calories, boost protein, and eliminate sugar spikes.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: isDark ? Colors.white70 : AppColors.textSecondaryLight,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Search Field
                  Container(
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.cardDark : AppColors.cardLight,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: isDark ? AppColors.shadowDark : AppColors.shadowLight,
                      border: Border.all(
                        color: isDark ? AppColors.borderDark : AppColors.borderLight,
                      ),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: TextField(
                      controller: _searchController,
                      onChanged: _filterSwaps,
                      style: TextStyle(
                        fontSize: 14,
                        color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                      ),
                      decoration: const InputDecoration(
                        hintText: 'Search food item (e.g. White Rice, Soft Drink, Fried Chicken)...',
                        hintStyle: TextStyle(fontSize: 13),
                        prefixIcon: Icon(Icons.search_rounded, size: 20),
                        border: InputBorder.none,
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Category Filter Chips
                  SizedBox(
                    height: 36,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: categories.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final cat = categories[index];
                        final isSelected = _selectedCategory == cat;
                        return ChoiceChip(
                          label: Text(
                            cat,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                              color: isSelected
                                  ? Colors.white
                                  : (isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight),
                            ),
                          ),
                          selected: isSelected,
                          selectedColor: AppColors.primaryGreen,
                          backgroundColor: isDark ? AppColors.cardDark : AppColors.cardLight,
                          onSelected: (selected) {
                            if (selected) {
                              setState(() {
                                _selectedCategory = cat;
                              });
                              _filterSwaps(_searchController.text);
                            }
                          },
                        );
                      },
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Swap Cards List
                  ..._displayedSwaps.map((swap) => _buildSwapCard(swap, isDark)),

                  if (_displayedSwaps.isEmpty)
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          children: [
                            const Icon(Icons.search_off_rounded, size: 48, color: AppColors.textSecondaryLight),
                            const SizedBox(height: 12),
                            Text(
                              'No swaps found for "${_searchController.text}"',
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                    ),

                  const SizedBox(height: 32),
                ],
              ),
            ),
    );
  }

  Widget _buildSwapCard(FoodSwap swap, bool isDark) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : AppColors.cardLight,
        borderRadius: BorderRadius.circular(24),
        boxShadow: isDark ? AppColors.shadowDark : AppColors.shadowLight,
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Original Item Box
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Text(swap.original.imageEmoji, style: const TextStyle(fontSize: 24)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        swap.original.name,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                        ),
                      ),
                      Text(
                        '${swap.original.calories.round()} kcal | P: ${swap.original.protein.round()}g | C: ${swap.original.carbs.round()}g',
                        style: TextStyle(
                          fontSize: 11,
                          color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.red.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'Original',
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.red),
                  ),
                ),
              ],
            ),
          ),

          // Down Arrow Divider Badge
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Center(
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.primaryGreen.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.arrow_downward_rounded,
                  color: AppColors.primaryGreen,
                  size: 20,
                ),
              ),
            ),
          ),

          // Replacement Item Box
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.primaryGreen.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.primaryGreen.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                Text(swap.replacement.imageEmoji, style: const TextStyle(fontSize: 24)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        swap.replacement.name,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryGreen,
                        ),
                      ),
                      Text(
                        '${swap.replacement.calories.round()} kcal | P: ${swap.replacement.protein.round()}g | Fiber: ${swap.replacement.fiber.toStringAsFixed(1)}g',
                        style: TextStyle(
                          fontSize: 11,
                          color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.primaryGreen,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'Recommended',
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Goal Reason & Macro Impact Badges
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.lightbulb_rounded, color: Colors.amber, size: 16),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  swap.goalReason,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.35,
                    fontStyle: FontStyle.italic,
                    color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Action Buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TextButton.icon(
                onPressed: () {
                  context.push('${AppRoutes.aiChatConversation}?prompt=${Uri.encodeComponent("How do I prepare ${swap.replacement.name}?")}');
                },
                icon: const Icon(Icons.chat_bubble_outline_rounded, size: 15, color: Color(0xFF6366F1)),
                label: const Text(
                  'Ask Recipe',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF6366F1)),
                ),
              ),
              ElevatedButton.icon(
                onPressed: () => _logReplacement(swap.replacement),
                icon: const Icon(Icons.add_rounded, size: 16, color: Colors.white),
                label: const Text(
                  'Log Replacement',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryGreen,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
