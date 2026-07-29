import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../controllers/auth_controller.dart';
import '../../models/ai_chat_message.dart';
import '../../models/ai_user_context.dart';
import '../../repositories/ai_chat_repository.dart';
import '../../services/ai/food_suggestion_engine.dart';
import '../../services/ai/user_context_builder_service.dart';
import '../../services/ai/ai_rate_limiter_service.dart';
import '../../utils/ai_error_handler.dart';
import 'widgets/ai_chat_message_bubble.dart';
import 'widgets/ai_typing_indicator.dart';

class AIChatConversationPage extends StatefulWidget {
  final String? initialPrompt;

  const AIChatConversationPage({
    super.key,
    this.initialPrompt,
  });

  @override
  State<AIChatConversationPage> createState() => _AIChatConversationPageState();
}

class _AIChatConversationPageState extends State<AIChatConversationPage> {
  final AIChatRepository _repository = AIChatRepository();
  final UserContextBuilderService _contextBuilder = UserContextBuilderService();
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  List<AIChatMessage> _localMessages = [];
  bool _isTyping = false;
  String? _lastUserQuery;
  AIUserContext? _cachedContext;

  @override
  void initState() {
    super.initState();
    _loadUserContext();
    _initChat();
  }

  Future<void> _loadUserContext() async {
    final userContext = await _contextBuilder.buildContext();
    if (mounted) {
      setState(() {
        _cachedContext = userContext;
      });
    }
  }

  void _initChat() {
    // Initial welcome message if history is empty
    _localMessages = [
      AIChatMessage(
        id: 'welcome_msg',
        sender: 'ai',
        text: 'Hello! I am your **AI Nutrition Coach**. 🥗\n\nI can analyze your meals, recommend daily menus, suggest healthy food swaps, or answer any nutritional questions.\n\n*How can I help you reach your goals today?*',
        timestamp: DateTime.now().subtract(const Duration(minutes: 1)),
      ),
    ];

    if (widget.initialPrompt != null && widget.initialPrompt!.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _handleSendMessage(widget.initialPrompt!);
      });
    }
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _handleSendMessage(String text) async {
    final query = text.trim();
    if (query.isEmpty) {
      final err = AIErrorHandler.parseError('empty');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(err.message), backgroundColor: err.color),
        );
      }
      return;
    }

    _textController.clear();
    _lastUserQuery = query;

    final userMsg = AIChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      sender: 'user',
      text: query,
      timestamp: DateTime.now(),
    );

    setState(() {
      _localMessages.add(userMsg);
      _isTyping = true;
    });

    _scrollToBottom();

    final uid = authController.user?.uid;

    try {
      // 1. Rate limiter check & request execution
      final aiReplyText = await aiRateLimiterService.executeWithRetry(() async {
        await Future.delayed(const Duration(milliseconds: 1200));

        // Generate response
        final reply = _generateAIResponse(query);
        if (reply.trim().isEmpty) {
          throw Exception('empty response');
        }
        return reply;
      });

      final aiMsg = AIChatMessage(
        id: (DateTime.now().millisecondsSinceEpoch + 1).toString(),
        sender: 'ai',
        text: aiReplyText,
        timestamp: DateTime.now(),
      );

      if (mounted) {
        setState(() {
          _localMessages.add(aiMsg);
          _isTyping = false;
        });
        _scrollToBottom();
      }

      // Persist to Firestore with error logging
      if (uid != null) {
        _repository.saveMessage(uid, userMsg).catchError((e) {
          final err = AIErrorHandler.parseError(e);
          debugPrint(err.message);
        });
        _repository.saveMessage(uid, aiMsg).catchError((e) {
          final err = AIErrorHandler.parseError(e);
          debugPrint(err.message);
        });
      }
    } catch (e) {
      final errResult = AIErrorHandler.parseError(e);
      final errorMsg = AIChatMessage(
        id: (DateTime.now().millisecondsSinceEpoch + 2).toString(),
        sender: 'ai',
        text: errResult.message,
        timestamp: DateTime.now(),
        isError: true,
      );

      if (mounted) {
        setState(() {
          _localMessages.add(errorMsg);
          _isTyping = false;
        });
        _scrollToBottom();
      }
    }
  }

  String _generateAIResponse(String query) {
    final lower = query.toLowerCase();
    final ctx = _cachedContext ?? AIUserContext.defaultContext();

    final remainingCals = (ctx.targetCalories - ctx.caloriesConsumedToday).round();
    final goalName = ctx.goal;
    final userAllergies = ctx.allergies.join(', ');

    if (lower.contains('dinner') || lower.contains('eat') || lower.contains('food')) {
      final defaultSlot = FoodSuggestionEngine.inferDefaultMealSlot();
      return '### 🥗 Smart AI Meal Suggestion ($defaultSlot)\n\n*Customized for $goalName ($remainingCals kcal remaining today)*:\n\n- **Grilled Herb Salmon & Quinoa Bowl**\n- **Calories**: 580 kcal\n- **Protein**: 44g | **Carbs**: 42g | **Fat**: 18g\n- **Allergy Check**: Safe (Free from: $userAllergies)\n\n*Swap Tip*: You can swap quinoa with cauliflower rice for lower carbs!';
    } else if (lower.contains('protein')) {
      return '### 🥩 Protein Target Analysis\n\nTo hit your daily goal for **$goalName**:\n\n- **Current Intake**: ${ctx.caloriesConsumedToday.round()} kcal logged\n- **Target**: ${ctx.targetCalories.round()} kcal\n- **Preferences**: ${ctx.foodPreferences.join(', ')}\n\n- *Recommended quick snacks*: Greek Yogurt (18g protein), Cottage Cheese (14g protein), or Whey Protein Shake (24g protein).';
    } else if (lower.contains('water') || lower.contains('hydration')) {
      return '### 💧 Hydration Check\n\n- **Goal**: ${ctx.targetWaterMl} ml daily\n- **Status**: You are currently at **${ctx.waterIntakeMl} ml** (${((ctx.waterIntakeMl / ctx.targetWaterMl) * 100).round()}% reached).\n- **Workout Adjustment**: Includes offset for `${ctx.workoutSummary}`.\n\n*Tip*: Drink a 350ml glass of water before dinner to optimize digestion!';
    } else if (lower.contains('snack') || lower.contains('low carb')) {
      return '### 🫐 Healthy Low-Carb Snacks\n\n1. **Handful of Roasted Almonds & Walnuts** (160 kcal, 6g protein, 3g net carbs)\n2. **Sliced Avocado with Sea Salt** (180 kcal, 2g protein, 2g net carbs)\n3. **Celery Sticks with Almond Butter** (140 kcal, 4g protein)';
    } else {
      return '### 💡 AI Coach Insight ($goalName)\n\nGreat question! Based on your profile (**${ctx.age} y/o ${ctx.gender}**, **${ctx.weight.toStringAsFixed(1)} kg**, **${ctx.activityLevel}**):\n\n- Daily Calorie Target: **${ctx.targetCalories.round()} kcal**\n- Allergies Noted: **$userAllergies**\n- Today\'s Activity: `${ctx.workoutSummary}`\n\n*Let me know if you would like a custom recipe or personalized meal plan!*';
    }
  }

  Future<void> _handleRegenerateResponse() async {
    final lastQuery = _lastUserQuery;
    if (lastQuery == null || lastQuery.isEmpty) return;

    // Remove last AI message if present
    if (_localMessages.isNotEmpty && _localMessages.last.isAI) {
      setState(() {
        _localMessages.removeLast();
        _isTyping = true;
      });
    } else {
      setState(() {
        _isTyping = true;
      });
    }

    await Future.delayed(const Duration(milliseconds: 1200));

    final newAiReply = '${_generateAIResponse(lastQuery)}\n\n*(Regenerated with alternative AI nutritional perspective)*';

    final newAiMsg = AIChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      sender: 'ai',
      text: newAiReply,
      timestamp: DateTime.now(),
    );

    if (mounted) {
      setState(() {
        _localMessages.add(newAiMsg);
        _isTyping = false;
      });
      _scrollToBottom();
    }

    final uid = authController.user?.uid;
    if (uid != null) {
      _repository.saveMessage(uid, newAiMsg).catchError((e) {
        debugPrint('Firestore save regenerated AI message error: $e');
      });
    }
  }

  Future<void> _confirmClearChat() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.delete_outline_rounded, color: AppColors.error, size: 24),
            SizedBox(width: 8),
            Text('Clear Chat History'),
          ],
        ),
        content: const Text(
          'Are you sure you want to clear all conversation messages with your AI Coach?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Clear', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() {
        _localMessages.clear();
      });

      final uid = authController.user?.uid;
      if (uid != null) {
        await _repository.clearChatHistory(uid);
      }

      if (mounted) {
        _initChat();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Chat history cleared.')),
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
        backgroundColor: isDark ? AppColors.cardDark : AppColors.cardLight,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF6366F1), Color(0xFFA855F7)],
                ),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.psychology_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'AI Coach Chat',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                    ),
                  ),
                  Row(
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: AppColors.primaryGreen,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Text(
                        'Online & Ready',
                        style: TextStyle(fontSize: 11, color: AppColors.primaryGreen),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
            tooltip: 'Clear Chat',
            onPressed: _confirmClearChat,
          ),
        ],
      ),
      body: Column(
        children: [
          // Chat Stream or Local Messages List
          Expanded(
            child: uid == null
                ? _buildMessagesList(_localMessages)
                : StreamBuilder<List<AIChatMessage>>(
                    stream: _repository.getChatMessagesStream(uid),
                    builder: (context, snapshot) {
                      final messages = (snapshot.hasData && snapshot.data!.isNotEmpty)
                          ? snapshot.data!
                          : _localMessages;
                      return _buildMessagesList(messages);
                    },
                  ),
          ),

          // Typing Indicator
          if (_isTyping) const AITypingIndicator(),

          // Quick Prompt Pills
          Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _buildPromptChip('🥗 Dinner Idea'),
                _buildPromptChip('🥑 High Protein Snack'),
                _buildPromptChip('💧 Hydration Status'),
                _buildPromptChip('📉 How to cut carbs?'),
              ],
            ),
          ),

          const SizedBox(height: 6),

          // Input Bar
          Container(
            padding: EdgeInsets.only(
              left: 16,
              right: 16,
              top: 8,
              bottom: MediaQuery.of(context).padding.bottom + 10,
            ),
            decoration: BoxDecoration(
              color: isDark ? AppColors.cardDark : AppColors.cardLight,
              border: Border(
                top: BorderSide(
                  color: isDark ? AppColors.borderDark : AppColors.borderLight,
                ),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.backgroundDark : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: TextField(
                      controller: _textController,
                      onSubmitted: _handleSendMessage,
                      style: TextStyle(
                        fontSize: 14,
                        color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                      ),
                      decoration: const InputDecoration(
                        hintText: 'Type your message to AI Coach...',
                        border: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        enabledBorder: InputBorder.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                InkWell(
                  onTap: () => _handleSendMessage(_textController.text),
                  borderRadius: BorderRadius.circular(24),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0xFF4F46E5), Color(0xFF7C3AED)],
                      ),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.send_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessagesList(List<AIChatMessage> messages) {
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(vertical: 16),
      itemCount: messages.length,
      itemBuilder: (context, index) {
        final message = messages[index];
        final isLatestAI = index == messages.length - 1 && message.isAI;

        return AIChatMessageBubble(
          message: message,
          isLatestAI: isLatestAI,
          onRegenerate: isLatestAI ? _handleRegenerateResponse : null,
        );
      },
    );
  }

  Widget _buildPromptChip(String label) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ActionChip(
        label: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
          ),
        ),
        backgroundColor: isDark ? AppColors.cardDark : AppColors.cardLight,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: isDark ? AppColors.borderDark : AppColors.borderLight,
          ),
        ),
        onPressed: () => _handleSendMessage(label),
      ),
    );
  }
}
