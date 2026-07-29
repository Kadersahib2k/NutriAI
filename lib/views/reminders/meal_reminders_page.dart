import 'package:go_router/go_router.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/meal_reminder_item.dart';
import '../../services/notification_service.dart';
import '../../services/reminder_error_handler.dart';

class MealRemindersPage extends StatefulWidget {
  const MealRemindersPage({super.key});

  @override
  State<MealRemindersPage> createState() => _MealRemindersPageState();
}

class _MealRemindersPageState extends State<MealRemindersPage> {
  List<MealReminderItem> _mealReminders = MealReminderItem.getDefaultMealReminders();
  bool _masterEnabled = true;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadMealReminders();
  }

  Future<void> _loadMealReminders() async {
    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      _masterEnabled = prefs.getBool('meal_reminders_master_enabled') ?? true;
      final jsonString = prefs.getString('nutri_ai_meal_reminders');
      if (jsonString != null && jsonString.isNotEmpty) {
        final List<dynamic> jsonList = jsonDecode(jsonString);
        _mealReminders = jsonList.map((e) => MealReminderItem.fromJson(e as Map<String, dynamic>)).toList();
      } else {
        _mealReminders = MealReminderItem.getDefaultMealReminders();
      }
    } catch (e) {
      debugPrint('MealRemindersPage: Error loading reminders - $e');
      _mealReminders = MealReminderItem.getDefaultMealReminders();
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _saveMealReminders() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('meal_reminders_master_enabled', _masterEnabled);
      final jsonList = _mealReminders.map((e) => e.toJson()).toList();
      await prefs.setString('nutri_ai_meal_reminders', jsonEncode(jsonList));

      // Sync with Notification Service
      if (_masterEnabled) {
        for (var item in _mealReminders) {
          if (item.enabled) {
            await NotificationService.instance.scheduleNotification(
              id: item.mealType.index + 1001,
              title: item.title,
              body: item.message,
              categoryId: 'meals',
              time: item.time,
              repeatDays: item.repeatDays,
              targetRoute: '/food',
            );
          } else {
            await NotificationService.instance.cancelNotification(item.mealType.index + 1001);
          }
        }
      } else {
        await NotificationService.instance.cancelCategoryReminders('meals');
      }
    } catch (e) {
      debugPrint('MealRemindersPage: Error saving reminders - $e');
    }
  }

  void _toggleMaster(bool value) {
    setState(() {
      _masterEnabled = value;
    });
    _saveMealReminders();
  }

  void _toggleSlot(int index, bool value) {
    setState(() {
      _mealReminders[index] = _mealReminders[index].copyWith(enabled: value);
    });
    _saveMealReminders();
  }

  void _updateSlot(int index, MealReminderItem updated) {
    setState(() {
      _mealReminders[index] = updated;
    });
    _saveMealReminders();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final backgroundColor = isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);
    final cardColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final subtextColor = isDark ? Colors.grey[400]! : const Color(0xFF64748B);
    const emeraldAccent = Color(0xFF10B981);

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
          'Meal Reminders',
          style: TextStyle(
            color: textColor,
            fontSize: 20,
            fontWeight: FontWeight.bold,
            letterSpacing: -0.5,
          ),
        ),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: emeraldAccent))
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Master Card
                  _buildMasterCard(isDark, cardColor, textColor, subtextColor, emeraldAccent),
                  const SizedBox(height: 20),

                  Text(
                    'Daily Meal Slots',
                    style: TextStyle(
                      color: textColor,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // 4 Meal Slot Cards
                  ..._mealReminders.asMap().entries.map((entry) {
                    final index = entry.key;
                    final item = entry.value;
                    return _buildMealSlotCard(
                      context: context,
                      index: index,
                      item: item,
                      isDark: isDark,
                      cardColor: cardColor,
                      textColor: textColor,
                      subtextColor: subtextColor,
                      emeraldAccent: emeraldAccent,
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
    Color emeraldAccent,
  ) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _masterEnabled
              ? emeraldAccent.withValues(alpha: 0.3)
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
                colors: _masterEnabled
                    ? [emeraldAccent, const Color(0xFF059669)]
                    : [Colors.grey[500]!, Colors.grey[600]!],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.restaurant_rounded,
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
                  'Meal Reminders System',
                  style: TextStyle(
                    color: textColor,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _masterEnabled
                      ? 'Scheduled breakfast, lunch, snack & dinner alerts'
                      : 'All meal reminders are paused',
                  style: TextStyle(
                    color: subtextColor,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: _masterEnabled,
            activeColor: emeraldAccent,
            onChanged: _toggleMaster,
          ),
        ],
      ),
    );
  }

  Widget _buildMealSlotCard({
    required BuildContext context,
    required int index,
    required MealReminderItem item,
    required bool isDark,
    required Color cardColor,
    required Color textColor,
    required Color subtextColor,
    required Color emeraldAccent,
  }) {
    final IconData icon = _getMealIcon(item.mealType);
    final bool isEnabled = item.enabled && _masterEnabled;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isEnabled
              ? emeraldAccent.withValues(alpha: 0.3)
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
          // Header Row
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: emeraldAccent.withValues(alpha: isEnabled ? 0.15 : 0.05),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: isEnabled ? emeraldAccent : Colors.grey,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.mealName,
                      style: TextStyle(
                        color: textColor,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.title,
                      style: TextStyle(
                        color: isEnabled ? emeraldAccent : subtextColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: item.enabled,
                activeColor: emeraldAccent,
                onChanged: _masterEnabled ? (val) => _toggleSlot(index, val) : null,
              ),
            ],
          ),

          const SizedBox(height: 8),
          // Custom Message Preview Box
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF0F172A) : Colors.grey[100],
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Icon(Icons.chat_bubble_outline_rounded, size: 14, color: subtextColor),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '"${item.message}"',
                    style: TextStyle(
                      color: subtextColor,
                      fontSize: 11,
                      fontStyle: FontStyle.italic,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),

          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1, thickness: 0.5),
          ),

          // Details & Edit Button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.access_time_rounded, size: 14, color: emeraldAccent),
                      const SizedBox(width: 6),
                      Text(
                        'Time: ',
                        style: TextStyle(color: subtextColor, fontSize: 12),
                      ),
                      Text(
                        item.time,
                        style: TextStyle(
                          color: textColor,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.repeat_rounded, size: 14, color: emeraldAccent),
                      const SizedBox(width: 6),
                      Text(
                        'Repeat: ',
                        style: TextStyle(color: subtextColor, fontSize: 12),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: emeraldAccent.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          item.repeatDaysSummary,
                          style: TextStyle(
                            color: emeraldAccent,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              ElevatedButton.icon(
                onPressed: () => _openEditMealModal(context, index, item, emeraldAccent),
                icon: const Icon(Icons.edit_outlined, size: 14),
                label: const Text('Edit', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: emeraldAccent.withValues(alpha: 0.12),
                  foregroundColor: emeraldAccent,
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

  void _openEditMealModal(
    BuildContext context,
    int index,
    MealReminderItem item,
    Color emeraldAccent,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleController = TextEditingController(text: item.title);
    final messageController = TextEditingController(text: item.message);
    final timeController = TextEditingController(text: item.time);
    List<String> selectedDays = List.from(item.repeatDays);
    bool isEnabled = item.enabled;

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
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(_getMealIcon(item.mealType), color: emeraldAccent, size: 22),
                          const SizedBox(width: 10),
                          Text(
                            'Edit ${item.mealName} Reminder',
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

                  // Scheduled Time
                  const Text('Scheduled Time', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  const SizedBox(height: 6),
                  TextField(
                    controller: timeController,
                    readOnly: true,
                    onTap: () async {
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
                    decoration: InputDecoration(
                      hintText: 'Select time',
                      suffixIcon: Icon(Icons.access_time_rounded, color: emeraldAccent),
                      filled: true,
                      fillColor: isDark ? const Color(0xFF0F172A) : Colors.grey[100],
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Custom Notification Title
                  const Text('Custom Notification Title', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  const SizedBox(height: 6),
                  TextField(
                    controller: titleController,
                    decoration: InputDecoration(
                      hintText: 'e.g. 🍳 Time for Breakfast!',
                      filled: true,
                      fillColor: isDark ? const Color(0xFF0F172A) : Colors.grey[100],
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Custom Notification Message
                  const Text('Custom Notification Message', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  const SizedBox(height: 6),
                  TextField(
                    controller: messageController,
                    maxLines: 2,
                    decoration: InputDecoration(
                      hintText: 'e.g. Fuel your body with a healthy meal.',
                      filled: true,
                      fillColor: isDark ? const Color(0xFF0F172A) : Colors.grey[100],
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Repeat Days (Skip specific days)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Repeat Schedule (Tap to toggle days)',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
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
                          style: TextStyle(color: emeraldAccent, fontSize: 12),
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
                        selectedColor: emeraldAccent.withValues(alpha: 0.2),
                        checkmarkColor: emeraldAccent,
                        labelStyle: TextStyle(
                          color: isSelected ? emeraldAccent : Colors.grey,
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
                      const Text('Enable Reminder', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                      Switch(
                        value: isEnabled,
                        activeColor: emeraldAccent,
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
                        final inputTime = timeController.text.trim();

                        // 1. Validate Time Format
                        if (!ReminderErrorHandler.validateReminderTime(inputTime)) {
                          ReminderErrorHandler.showErrorModal(
                            context,
                            ReminderErrorType.invalidTime,
                            customDetail: 'The time "$inputTime" is invalid. Please pick a valid time.',
                          );
                          return;
                        }

                        // 2. Validate Duplicate Reminders
                        final otherTimes = _mealReminders
                            .asMap()
                            .entries
                            .where((e) => e.key != index && e.value.enabled)
                            .map((e) => e.value.time)
                            .toList();

                        if (isEnabled && ReminderErrorHandler.isDuplicateTime(otherTimes, inputTime)) {
                          ReminderErrorHandler.showErrorModal(
                            context,
                            ReminderErrorType.duplicateReminder,
                            customDetail: 'You already have another active meal reminder at $inputTime.',
                          );
                          return;
                        }

                        final updated = item.copyWith(
                          title: titleController.text.trim(),
                          message: messageController.text.trim(),
                          time: inputTime,
                          repeatDays: selectedDays,
                          enabled: isEnabled,
                        );
                        _updateSlot(index, updated);
                        Navigator.of(context).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('${item.mealName} reminder updated successfully!'),
                            backgroundColor: emeraldAccent,
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: emeraldAccent,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        elevation: 0,
                      ),
                      child: const Text(
                        'Save Meal Reminder',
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

  IconData _getMealIcon(MealType type) {
    switch (type) {
      case MealType.breakfast:
        return Icons.free_breakfast_rounded;
      case MealType.lunch:
        return Icons.wb_sunny_rounded;
      case MealType.snack:
        return Icons.apple_rounded;
      case MealType.dinner:
        return Icons.nights_stay_rounded;
    }
  }
}
