import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../app/routes/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../controllers/auth_controller.dart';
import '../../models/ai_chat_thread.dart';
import '../../repositories/ai_chat_repository.dart';

class AIChatHistoryPage extends StatefulWidget {
  const AIChatHistoryPage({super.key});

  @override
  State<AIChatHistoryPage> createState() => _AIChatHistoryPageState();
}

class _AIChatHistoryPageState extends State<AIChatHistoryPage> {
  final AIChatRepository _repository = AIChatRepository();
  final TextEditingController _searchController = TextEditingController();

  String _searchQuery = '';
  String _selectedCategory = 'All';

  final List<String> _categories = [
    'All',
    'Meal Planning',
    'Nutrition Advice',
    'Weight Loss',
    'Muscle Gain',
    'Healthy Swaps',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Curated initial default fallback threads if Firestore is empty
  List<AIChatThread> _getFallbackThreads() {
    final now = DateTime.now();
    return [
      AIChatThread(
        id: 'thread_1',
        title: 'High Protein Dinner Plan',
        category: 'Meal Planning',
        userMessage: 'Recommend a high-protein dinner under 600 calories.',
        aiResponse: 'Here is a 550 kcal Grilled Herb Salmon Bowl with Quinoa and Roasted Asparagus (48g Protein, 6g Fiber).',
        timestamp: now.subtract(const Duration(hours: 3)),
      ),
      AIChatThread(
        id: 'thread_2',
        title: 'Healthy Snack Alternatives',
        category: 'Healthy Swaps',
        userMessage: 'What can I replace potato chips with for crunch?',
        aiResponse: 'Try air-popped sea salt popcorn or roasted chickpeas! Saves over 160 kcal and provides +4g fiber.',
        timestamp: now.subtract(const Duration(days: 1)),
      ),
      AIChatThread(
        id: 'thread_3',
        title: 'Hydration & Water Intake',
        category: 'Nutrition Advice',
        userMessage: 'How much water should I drink during intense workouts?',
        aiResponse: 'Aim for 500 ml 2 hours before exercise, plus 250 ml every 20 minutes during your workout.',
        timestamp: now.subtract(const Duration(days: 2)),
      ),
    ];
  }

  Future<void> _confirmDeleteThread(AIChatThread thread) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Conversation?'),
        content: Text('Are you sure you want to delete "${thread.title}"? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.red),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final uid = authController.user?.uid;
      if (uid != null) {
        await _repository.deleteThread(uid, thread.id);
      }
      setState(() {});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Conversation deleted!')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final uid = authController.user?.uid;

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        title: Text(
          'Chat History',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
          ),
        ),
      ),
      body: Column(
        children: [
          // Search & Filter Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              children: [
                // Search Input Field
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
                    onChanged: (val) {
                      setState(() {
                        _searchQuery = val.toLowerCase().trim();
                      });
                    },
                    style: TextStyle(
                      fontSize: 14,
                      color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                    ),
                    decoration: const InputDecoration(
                      hintText: 'Search chat history by topic or question...',
                      hintStyle: TextStyle(fontSize: 13),
                      prefixIcon: Icon(Icons.search_rounded, size: 20),
                      border: InputBorder.none,
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                // Category Chips Bar
                SizedBox(
                  height: 36,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _categories.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final cat = _categories[index];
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
                          }
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),

          // Thread Stream List
          Expanded(
            child: StreamBuilder<List<AIChatThread>>(
              stream: uid != null ? _repository.getChatThreadsStream(uid) : Stream.value([]),
              builder: (context, snapshot) {
                List<AIChatThread> threads = snapshot.data ?? [];
                if (threads.isEmpty) {
                  threads = _getFallbackThreads();
                }

                // Filter by search query & category
                final filtered = threads.where((t) {
                  final matchesQuery = _searchQuery.isEmpty ||
                      t.title.toLowerCase().contains(_searchQuery) ||
                      t.userMessage.toLowerCase().contains(_searchQuery) ||
                      t.aiResponse.toLowerCase().contains(_searchQuery);
                  final matchesCategory = _selectedCategory == 'All' || t.category == _selectedCategory;
                  return matchesQuery && matchesCategory;
                }).toList();

                if (filtered.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.history_toggle_off_rounded, size: 48, color: AppColors.textSecondaryLight),
                          const SizedBox(height: 12),
                          Text(
                            _searchQuery.isNotEmpty ? 'No conversations match "$_searchQuery"' : 'No chat history found',
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final thread = filtered[index];
                    return _buildThreadCard(thread, isDark);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildThreadCard(AIChatThread thread, bool isDark) {
    final timeFormatted = _formatTimeAgo(thread.timestamp);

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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.primaryGreen.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  thread.category,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryGreen,
                  ),
                ),
              ),
              Row(
                children: [
                  Text(
                    timeFormatted,
                    style: TextStyle(
                      fontSize: 11,
                      color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.red),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: () => _confirmDeleteThread(thread),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 8),

          // User Question Title
          Text(
            thread.userMessage,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
            ),
          ),

          const SizedBox(height: 6),

          // AI Response Preview
          Text(
            thread.aiResponse,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              height: 1.35,
              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
            ),
          ),

          const SizedBox(height: 12),

          // Continue Chat Button
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () {
                context.push('${AppRoutes.aiChatConversation}?prompt=${Uri.encodeComponent(thread.userMessage)}');
              },
              icon: const Icon(Icons.chat_bubble_outline_rounded, size: 15, color: AppColors.primaryGreen),
              label: const Text(
                'Continue Chat ➔',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primaryGreen),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatTimeAgo(DateTime dateTime) {
    final diff = DateTime.now().difference(dateTime);
    if (diff.inMinutes < 60) {
      return '${diff.inMinutes}m ago';
    } else if (diff.inHours < 24) {
      return '${diff.inHours}h ago';
    } else {
      return '${diff.inDays}d ago';
    }
  }
}
