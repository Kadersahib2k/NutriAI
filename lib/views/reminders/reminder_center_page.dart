import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../controllers/reminder_controller.dart';
import '../../models/habit_reminder.dart';

class ReminderCenterPage extends StatefulWidget {
  const ReminderCenterPage({super.key});

  @override
  State<ReminderCenterPage> createState() => _ReminderCenterPageState();
}

class _ReminderCenterPageState extends State<ReminderCenterPage> {
  @override
  void initState() {
    super.initState();
    reminderController.init();
    reminderController.addListener(_onControllerUpdate);
  }

  @override
  void dispose() {
    reminderController.removeListener(_onControllerUpdate);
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
          'Reminder Center',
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
            icon: Icon(Icons.history_rounded, color: textColor),
            onPressed: () => context.push('/reminders/history'),
            tooltip: 'Notification History',
          ),
          IconButton(
            icon: Icon(Icons.settings_outlined, color: textColor),
            onPressed: () => context.push('/reminders/settings'),
            tooltip: 'Reminder Settings',
          ),
          IconButton(
            icon: Icon(Icons.refresh_rounded, color: textColor),
            onPressed: () => reminderController.init(),
            tooltip: 'Reset to Defaults',
          ),
        ],
      ),
      body: reminderController.isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF10B981)))
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Master Toggle Header Card
                  _buildMasterCard(isDark, cardColor, textColor, subtextColor),
                  const SizedBox(height: 14),

                  // Habit Tracker Navigation Banner
                  GestureDetector(
                    onTap: () => context.push('/habits'),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF6366F1), Color(0xFF4F46E5)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF6366F1).withValues(alpha: 0.3),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.insights_rounded, color: Colors.white, size: 22),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Dedicated Habit Tracker',
                                  style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'Track daily, weekly & monthly completion stats',
                                  style: TextStyle(color: Colors.white70, fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white, size: 16),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Section Title
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Active Reminders',
                        style: TextStyle(
                          color: textColor,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFF10B981).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${reminderController.activeCount} / ${reminderController.totalCount} Enabled',
                          style: const TextStyle(
                            color: Color(0xFF10B981),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // List of 6 Reminders
                  ...reminderController.reminders.map((reminder) {
                    return _buildReminderCard(
                      context: context,
                      reminder: reminder,
                      isDark: isDark,
                      cardColor: cardColor,
                      textColor: textColor,
                      subtextColor: subtextColor,
                    );
                  }),
                ],
              ),
            ),
    );
  }

  Widget _buildMasterCard(
    bool isDark,
    Color cardColor,
    Color textColor,
    Color subtextColor,
  ) {
    final masterOn = reminderController.masterEnabled;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: masterOn
              ? const Color(0xFF10B981).withValues(alpha: 0.3)
              : (isDark ? Colors.white10 : Colors.grey[200]!),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: masterOn
                    ? [const Color(0xFF10B981), const Color(0xFF059669)]
                    : [Colors.grey[500]!, Colors.grey[600]!],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.notifications_active_rounded,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Master Reminders',
                  style: TextStyle(
                    color: textColor,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  masterOn ? 'All active reminders running' : 'All reminders paused',
                  style: TextStyle(
                    color: subtextColor,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: masterOn,
            activeColor: const Color(0xFF10B981),
            onChanged: (val) => reminderController.toggleMaster(val),
          ),
        ],
      ),
    );
  }

  Widget _buildReminderCard({
    required BuildContext context,
    required HabitReminder reminder,
    required bool isDark,
    required Color cardColor,
    required Color textColor,
    required Color subtextColor,
  }) {
    final CategoryTheme theme = _getCategoryTheme(reminder.category);
    final bool isEnabled = reminder.enabled && reminderController.masterEnabled;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isEnabled
              ? theme.accentColor.withValues(alpha: 0.3)
              : (isDark ? Colors.white.withValues(alpha: 0.05) : Colors.grey[200]!),
          width: 1,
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row: Icon, Title, Category Badge, Switch Status (On / Off)
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: theme.accentColor.withValues(alpha: isEnabled ? 0.15 : 0.05),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  theme.icon,
                  color: isEnabled ? theme.accentColor : Colors.grey,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            reminder.title,
                            style: TextStyle(
                              color: isEnabled ? textColor : subtextColor,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      reminder.description,
                      style: TextStyle(
                        color: subtextColor,
                        fontSize: 11,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              // Status (On / Off Switch)
              Column(
                children: [
                  Switch(
                    value: reminder.enabled,
                    activeColor: theme.accentColor,
                    onChanged: reminderController.masterEnabled
                        ? (val) => reminderController.toggleReminder(reminder.id, val)
                        : null,
                  ),
                  Text(
                    reminder.enabled ? 'ON' : 'OFF',
                    style: TextStyle(
                      color: reminder.enabled ? theme.accentColor : Colors.grey,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1, thickness: 0.5),
          ),

          // Detail Info & Edit Button Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Time & Repeat Schedule Column
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Time Display
                    Row(
                      children: [
                        Icon(Icons.access_time_rounded, size: 14, color: theme.accentColor),
                        const SizedBox(width: 6),
                        Text(
                          'Time: ',
                          style: TextStyle(
                            color: subtextColor,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            reminder.time,
                            style: TextStyle(
                              color: textColor,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    // Repeat Schedule Display
                    Row(
                      children: [
                        Icon(Icons.repeat_rounded, size: 14, color: theme.accentColor),
                        const SizedBox(width: 6),
                        Text(
                          'Repeat: ',
                          style: TextStyle(
                            color: subtextColor,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: theme.accentColor.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            reminder.repeatScheduleText,
                            style: TextStyle(
                              color: theme.accentColor,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Edit Button
              ElevatedButton.icon(
                onPressed: () => _openEditReminderModal(context, reminder, theme),
                icon: const Icon(Icons.edit_outlined, size: 14),
                label: const Text('Edit', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.accentColor.withValues(alpha: 0.12),
                  foregroundColor: theme.accentColor,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _openEditReminderModal(
    BuildContext context,
    HabitReminder reminder,
    CategoryTheme theme,
  ) {
    if (reminder.category == ReminderCategory.meal) {
      context.push('/reminders/meals');
      return;
    }
    if (reminder.category == ReminderCategory.water) {
      context.push('/reminders/water');
      return;
    }
    if (reminder.category == ReminderCategory.workout) {
      context.push('/reminders/workout');
      return;
    }
    if (reminder.category == ReminderCategory.weightCheck) {
      context.push('/reminders/weight');
      return;
    }
    if (reminder.category == ReminderCategory.aiTip) {
      context.push('/reminders/ai-tips');
      return;
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleController = TextEditingController(text: reminder.title);
    final timeController = TextEditingController(text: reminder.time);
    List<String> selectedDays = List.from(reminder.repeatDays);
    bool isEnabled = reminder.enabled;

    final allDays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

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
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Modal Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(theme.icon, color: theme.accentColor, size: 22),
                          const SizedBox(width: 10),
                          Text(
                            'Edit ${reminder.categoryName} Reminder',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded, size: 20),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                  const Divider(),
                  const SizedBox(height: 12),

                  // Title Field
                  const Text('Title', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  const SizedBox(height: 6),
                  TextField(
                    controller: titleController,
                    decoration: InputDecoration(
                      hintText: 'Enter reminder title',
                      filled: true,
                      fillColor: isDark ? const Color(0xFF334155) : Colors.grey[100],
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Time Schedule Field
                  const Text('Time / Schedule', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  const SizedBox(height: 6),
                  TextField(
                    controller: timeController,
                    decoration: InputDecoration(
                      hintText: 'e.g. 08:00 AM or Every 2 hours',
                      suffixIcon: IconButton(
                        icon: Icon(Icons.access_time, color: theme.accentColor),
                        onPressed: () async {
                          final picked = await showTimePicker(
                            context: context,
                            initialTime: const TimeOfDay(hour: 8, minute: 0),
                          );
                          if (picked != null) {
                            setModalState(() {
                              timeController.text = picked.format(context);
                            });
                          }
                        },
                      ),
                      filled: true,
                      fillColor: isDark ? const Color(0xFF334155) : Colors.grey[100],
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Repeat Schedule Days Selection
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Repeat Days', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                      TextButton(
                        onPressed: () {
                          setModalState(() {
                            if (selectedDays.length == 7) {
                              selectedDays.clear();
                            } else {
                              selectedDays = List.from(allDays);
                            }
                          });
                        },
                        child: Text(
                          selectedDays.length == 7 ? 'Deselect All' : 'Select All',
                          style: TextStyle(color: theme.accentColor, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: allDays.map((day) {
                      final isSelected = selectedDays.contains(day);
                      return FilterChip(
                        label: Text(day),
                        selected: isSelected,
                        selectedColor: theme.accentColor.withValues(alpha: 0.2),
                        checkmarkColor: theme.accentColor,
                        labelStyle: TextStyle(
                          color: isSelected ? theme.accentColor : Colors.grey,
                          fontSize: 11,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        ),
                        onSelected: (selected) {
                          setModalState(() {
                            if (selected) {
                              selectedDays.add(day);
                            } else {
                              selectedDays.remove(day);
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),

                  // Status Toggle Switch
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Enable Reminder Status', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                      Switch(
                        value: isEnabled,
                        activeColor: theme.accentColor,
                        onChanged: (val) {
                          setModalState(() {
                            isEnabled = val;
                          });
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Save Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        final updated = reminder.copyWith(
                          title: titleController.text.trim(),
                          time: timeController.text.trim(),
                          repeatDays: selectedDays,
                          enabled: isEnabled,
                        );
                        reminderController.updateReminder(updated);
                        Navigator.of(context).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('${reminder.title} updated successfully!'),
                            backgroundColor: theme.accentColor,
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: theme.accentColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        elevation: 0,
                      ),
                      child: const Text(
                        'Save Reminder Changes',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                      ),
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

  CategoryTheme _getCategoryTheme(ReminderCategory category) {
    switch (category) {
      case ReminderCategory.meal:
        return CategoryTheme(
          icon: Icons.restaurant_rounded,
          accentColor: const Color(0xFF10B981), // Emerald Green
        );
      case ReminderCategory.water:
        return CategoryTheme(
          icon: Icons.water_drop_rounded,
          accentColor: const Color(0xFF3B82F6), // Blue
        );
      case ReminderCategory.workout:
        return CategoryTheme(
          icon: Icons.fitness_center_rounded,
          accentColor: const Color(0xFFF97316), // Orange
        );
      case ReminderCategory.weightCheck:
        return CategoryTheme(
          icon: Icons.monitor_weight_rounded,
          accentColor: const Color(0xFF8B5CF6), // Purple
        );
      case ReminderCategory.sleep:
        return CategoryTheme(
          icon: Icons.bedtime_rounded,
          accentColor: const Color(0xFF6366F1), // Indigo
        );
      case ReminderCategory.aiTip:
        return CategoryTheme(
          icon: Icons.auto_awesome_rounded,
          accentColor: const Color(0xFF06B6D4), // Cyan
        );
    }
  }
}

class CategoryTheme {
  final IconData icon;
  final Color accentColor;
  CategoryTheme({required this.icon, required this.accentColor});
}
