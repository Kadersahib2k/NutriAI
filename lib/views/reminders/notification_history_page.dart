import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../controllers/notification_history_controller.dart';
import '../../models/notification_history_item.dart';

class NotificationHistoryPage extends StatefulWidget {
  const NotificationHistoryPage({super.key});

  @override
  State<NotificationHistoryPage> createState() => _NotificationHistoryPageState();
}

class _NotificationHistoryPageState extends State<NotificationHistoryPage> {
  String _selectedCategory = 'All';

  @override
  void initState() {
    super.initState();
    notificationHistoryController.init();
    notificationHistoryController.addListener(_onControllerUpdate);
  }

  @override
  void dispose() {
    notificationHistoryController.removeListener(_onControllerUpdate);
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

    final filteredItems = _getFilteredItems(notificationHistoryController.items);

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
          'Notification History',
          style: TextStyle(
            color: textColor,
            fontSize: 20,
            fontWeight: FontWeight.bold,
            letterSpacing: -0.5,
          ),
        ),
        centerTitle: true,
        actions: [
          if (notificationHistoryController.items.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep_rounded, color: Colors.redAccent),
              tooltip: 'Clear All',
              onPressed: () => _confirmClearAll(context),
            ),
        ],
      ),
      body: notificationHistoryController.isLoading
          ? const Center(child: CircularProgressIndicator(color: emeraldAccent))
          : Column(
              children: [
                // Top Summary & Mark All Read Bar
                if (notificationHistoryController.items.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Text(
                              '${notificationHistoryController.items.length} Notifications',
                              style: TextStyle(color: subtextColor, fontSize: 13, fontWeight: FontWeight.w600),
                            ),
                            if (notificationHistoryController.unreadCount > 0) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.blue,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  '${notificationHistoryController.unreadCount} UNREAD',
                                  style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                          ],
                        ),
                        if (notificationHistoryController.unreadCount > 0)
                          GestureDetector(
                            onTap: () => notificationHistoryController.markAllAsOpened(),
                            child: const Text(
                              'Mark All Read',
                              style: TextStyle(color: emeraldAccent, fontSize: 12, fontWeight: FontWeight.bold),
                            ),
                          ),
                      ],
                    ),
                  ),

                // Category Filter Chips Row
                _buildCategoryFilters(isDark, cardColor, textColor, emeraldAccent),
                const SizedBox(height: 12),

                // Notification History List
                Expanded(
                  child: filteredItems.isEmpty
                      ? _buildEmptyState(textColor, subtextColor)
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                          itemCount: filteredItems.length,
                          itemBuilder: (context, index) {
                            final item = filteredItems[index];
                            return _buildNotificationCard(
                              context: context,
                              item: item,
                              isDark: isDark,
                              cardColor: cardColor,
                              textColor: textColor,
                              subtextColor: subtextColor,
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }

  List<NotificationHistoryItem> _getFilteredItems(List<NotificationHistoryItem> all) {
    if (_selectedCategory == 'All') return all;
    if (_selectedCategory == 'Unread') return all.where((i) => !i.opened).toList();
    if (_selectedCategory == 'Meals') return all.where((i) => i.category == 'meals').toList();
    if (_selectedCategory == 'Water') return all.where((i) => i.category == 'water').toList();
    if (_selectedCategory == 'Workout') return all.where((i) => i.category == 'workout').toList();
    if (_selectedCategory == 'AI Tips') return all.where((i) => i.category == 'ai_tips').toList();
    return all;
  }

  Widget _buildCategoryFilters(
    bool isDark,
    Color cardColor,
    Color textColor,
    Color emeraldAccent,
  ) {
    final categories = ['All', 'Unread', 'Meals', 'Water', 'Workout', 'AI Tips'];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: categories.map((cat) {
          final isSelected = _selectedCategory == cat;

          return Container(
            margin: const EdgeInsets.only(right: 8),
            child: FilterChip(
              selected: isSelected,
              label: Text(cat),
              labelStyle: TextStyle(
                color: isSelected ? Colors.white : textColor,
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
              backgroundColor: cardColor,
              selectedColor: emeraldAccent,
              checkmarkColor: Colors.white,
              onSelected: (val) {
                setState(() {
                  _selectedCategory = cat;
                });
              },
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildNotificationCard({
    required BuildContext context,
    required NotificationHistoryItem item,
    required bool isDark,
    required Color cardColor,
    required Color textColor,
    required Color subtextColor,
  }) {
    final Color categoryColor = _getCategoryColor(item.category);
    final IconData categoryIcon = _getCategoryIcon(item.category);
    final String timeAgoText = _getTimeAgo(item.timeSent);

    return Dismissible(
      key: Key(item.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.redAccent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
      ),
      onDismissed: (_) => notificationHistoryController.deleteHistoryItem(item.id),
      child: GestureDetector(
        onTap: () {
          notificationHistoryController.markAsOpened(item.id);
          if (item.targetRoute.isNotEmpty) {
            context.push(item.targetRoute);
          }
        },
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: item.opened ? cardColor : categoryColor.withValues(alpha: isDark ? 0.15 : 0.06),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: !item.opened
                  ? categoryColor.withValues(alpha: 0.3)
                  : (isDark ? Colors.white.withValues(alpha: 0.05) : Colors.grey[200]!),
              width: !item.opened ? 1.5 : 1.0,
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Category Icon
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: categoryColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      categoryIcon,
                      color: categoryColor,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),

                  // Title & Message
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.title,
                          style: TextStyle(
                            color: textColor,
                            fontSize: 15,
                            fontWeight: item.opened ? FontWeight.w600 : FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item.message,
                          style: TextStyle(
                            color: subtextColor,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Delete Action Button
                  IconButton(
                    icon: Icon(Icons.close_rounded, size: 18, color: subtextColor),
                    onPressed: () => notificationHistoryController.deleteHistoryItem(item.id),
                  ),
                ],
              ),

              const SizedBox(height: 12),
              const Divider(height: 1, thickness: 0.5),
              const SizedBox(height: 8),

              // Time Sent & Opened Status Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(Icons.access_time_rounded, size: 14, color: subtextColor),
                      const SizedBox(width: 4),
                      Text(
                        timeAgoText,
                        style: TextStyle(color: subtextColor, fontSize: 11),
                      ),
                    ],
                  ),

                  // Status Badge
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: item.opened
                          ? Colors.grey.withValues(alpha: 0.12)
                          : categoryColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          item.opened ? Icons.done_all_rounded : Icons.mark_email_unread_rounded,
                          size: 12,
                          color: item.opened ? Colors.grey : categoryColor,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          item.opened ? 'Opened' : 'Unread',
                          style: TextStyle(
                            color: item.opened ? Colors.grey : categoryColor,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(Color textColor, Color subtextColor) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.notifications_off_rounded, size: 64, color: subtextColor.withValues(alpha: 0.5)),
          const SizedBox(height: 16),
          Text(
            'No Notification History',
            style: TextStyle(color: textColor, fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text(
            'Received reminders & notifications will appear here.',
            style: TextStyle(color: subtextColor, fontSize: 13),
          ),
        ],
      ),
    );
  }

  void _confirmClearAll(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Clear All History?'),
          content: const Text('Are you sure you want to delete all notification history? This action cannot be undone.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                notificationHistoryController.clearAllHistory();
                Navigator.of(ctx).pop();
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
              child: const Text('Clear All', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  Color _getCategoryColor(String cat) {
    switch (cat) {
      case 'meals':
        return const Color(0xFF10B981);
      case 'water':
        return const Color(0xFF3B82F6);
      case 'workout':
        return const Color(0xFFF97316);
      case 'weightCheck':
        return const Color(0xFF8B5CF6);
      case 'ai_tips':
        return const Color(0xFF06B6D4);
      default:
        return const Color(0xFF6366F1);
    }
  }

  IconData _getCategoryIcon(String cat) {
    switch (cat) {
      case 'meals':
        return Icons.restaurant_rounded;
      case 'water':
        return Icons.water_drop_rounded;
      case 'workout':
        return Icons.fitness_center_rounded;
      case 'weightCheck':
        return Icons.monitor_weight_rounded;
      case 'ai_tips':
        return Icons.auto_awesome_rounded;
      default:
        return Icons.notifications_active_rounded;
    }
  }

  String _getTimeAgo(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} mins ago';
    if (diff.inHours < 24) return '${diff.inHours} hours ago';
    if (diff.inDays == 1) return 'Yesterday';
    return '${diff.inDays} days ago';
  }
}
