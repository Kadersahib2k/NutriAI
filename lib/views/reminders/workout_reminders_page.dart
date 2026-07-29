import 'package:go_router/go_router.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/workout_reminder_model.dart';
import '../../services/notification_service.dart';

class WorkoutRemindersPage extends StatefulWidget {
  const WorkoutRemindersPage({super.key});

  @override
  State<WorkoutRemindersPage> createState() => _WorkoutRemindersPageState();
}

class _WorkoutRemindersPageState extends State<WorkoutRemindersPage> {
  WorkoutReminderModel _settings = WorkoutReminderModel.defaultSettings();
  bool _isLoading = true;

  final allDays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  final List<Map<String, String>> _motivationalPresets = [
    {
      'title': '🏋️ Ready for today\'s workout?',
      'message': 'Let\'s move! Stay consistent with your daily goal.',
    },
    {
      'title': '🔥 Time to Sweat & Conquer!',
      'message': 'Crush your exercise target today. You\'ve got this!',
    },
    {
      'title': '💪 Workout Session Alert',
      'message': 'Consistency builds strength! Time for your workout.',
    },
  ];

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = prefs.getString('nutri_ai_workout_reminder');
      if (jsonString != null && jsonString.isNotEmpty) {
        final Map<String, dynamic> jsonMap = jsonDecode(jsonString);
        _settings = WorkoutReminderModel.fromJson(jsonMap);
      } else {
        _settings = WorkoutReminderModel.defaultSettings();
      }
    } catch (e) {
      debugPrint('WorkoutRemindersPage: Error loading settings - $e');
      _settings = WorkoutReminderModel.defaultSettings();
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _saveSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('nutri_ai_workout_reminder', jsonEncode(_settings.toJson()));

      if (_settings.enabled) {
        // Main workout notification
        await NotificationService.instance.scheduleNotification(
          id: 7771,
          title: _settings.notificationTitle,
          body: _settings.notificationMessage,
          categoryId: 'workout',
          time: _settings.time,
          repeatDays: _settings.repeatDays,
          targetRoute: '/exercise',
        );

        // Pre-workout alert if enabled
        if (_settings.preWorkoutAlert) {
          await NotificationService.instance.scheduleNotification(
            id: 7772,
            title: '🍌 Pre-Workout Prep',
            body: 'Grab a quick carb snack and hydrate 30 mins before your session!',
            categoryId: 'workout',
            time: '${_settings.time} (-30 mins)',
            repeatDays: _settings.repeatDays,
            targetRoute: '/exercise',
          );
        }

        // Post-workout alert if enabled
        if (_settings.postWorkoutAlert) {
          await NotificationService.instance.scheduleNotification(
            id: 7773,
            title: '🥤 Post-Workout Recovery',
            body: 'Great job! Log your workout & refuel with protein.',
            categoryId: 'workout',
            time: '${_settings.time} (+30 mins)',
            repeatDays: _settings.repeatDays,
            targetRoute: '/exercise',
          );
        }
      } else {
        await NotificationService.instance.cancelCategoryReminders('workout');
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Workout reminder settings saved!'),
            backgroundColor: Color(0xFFF97316),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      debugPrint('WorkoutRemindersPage: Error saving settings - $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final backgroundColor = isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);
    final cardColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final subtextColor = isDark ? Colors.grey[400]! : const Color(0xFF64748B);
    const orangeAccent = Color(0xFFF97316);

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
          'Workout Reminders',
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
          ? const Center(child: CircularProgressIndicator(color: orangeAccent))
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Master Card
                  _buildMasterCard(isDark, cardColor, textColor, subtextColor, orangeAccent),
                  const SizedBox(height: 20),

                  // 1. Time Selection Card
                  _buildSectionHeader('Workout Time & Schedule', textColor),
                  const SizedBox(height: 10),
                  _buildTimeCard(isDark, cardColor, textColor, subtextColor, orangeAccent),
                  const SizedBox(height: 20),

                  // 2. Days Selector Card
                  _buildSectionHeader('Select Workout Days', textColor),
                  const SizedBox(height: 10),
                  _buildDaysCard(isDark, cardColor, textColor, subtextColor, orangeAccent),
                  const SizedBox(height: 20),

                  // 3. Motivational Messages Card
                  _buildSectionHeader('Motivational Notification', textColor),
                  const SizedBox(height: 10),
                  _buildMotivationalCard(isDark, cardColor, textColor, subtextColor, orangeAccent),
                  const SizedBox(height: 20),

                  // 4. Pre & Post Workout Alerts Card
                  _buildPrePostCard(isDark, cardColor, textColor, subtextColor, orangeAccent),
                  const SizedBox(height: 28),

                  // Save Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _saveSettings,
                      icon: const Icon(Icons.save_rounded, size: 20),
                      label: const Text(
                        'Save Workout Reminders',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: orangeAccent,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 0,
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildSectionHeader(String title, Color textColor) {
    return Text(
      title,
      style: TextStyle(
        color: textColor,
        fontSize: 16,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Widget _buildMasterCard(
    bool isDark,
    Color cardColor,
    Color textColor,
    Color subtextColor,
    Color orangeAccent,
  ) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _settings.enabled
              ? orangeAccent.withValues(alpha: 0.3)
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
                colors: _settings.enabled
                    ? [orangeAccent, const Color(0xFFEA580C)]
                    : [Colors.grey[500]!, Colors.grey[600]!],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.fitness_center_rounded,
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
                  'Workout Reminders',
                  style: TextStyle(
                    color: textColor,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _settings.enabled ? 'Motivational exercise alerts active' : 'Workout reminders paused',
                  style: TextStyle(
                    color: subtextColor,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: _settings.enabled,
            activeColor: orangeAccent,
            onChanged: (val) {
              setState(() {
                _settings = _settings.copyWith(enabled: val);
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildTimeCard(
    bool isDark,
    Color cardColor,
    Color textColor,
    Color subtextColor,
    Color orangeAccent,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.grey[200]!,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Reminder Time',
                style: TextStyle(color: textColor, fontSize: 14, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 2),
              Text(
                'Alert scheduled at ${_settings.time}',
                style: TextStyle(color: subtextColor, fontSize: 12),
              ),
            ],
          ),
          InkWell(
            onTap: () async {
              final picked = await showTimePicker(
                context: context,
                initialTime: const TimeOfDay(hour: 17, minute: 30),
              );
              if (picked != null && mounted) {
                setState(() {
                  _settings = _settings.copyWith(time: picked.format(context));
                });
              }
            },
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: orangeAccent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(Icons.access_time_rounded, size: 16, color: orangeAccent),
                  const SizedBox(width: 8),
                  Text(
                    _settings.time,
                    style: TextStyle(
                      color: orangeAccent,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDaysCard(
    bool isDark,
    Color cardColor,
    Color textColor,
    Color subtextColor,
    Color orangeAccent,
  ) {
    List<String> selectedDays = List.from(_settings.repeatDays);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.grey[200]!,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Active Days (${_settings.repeatDaysSummary})',
                style: TextStyle(color: subtextColor, fontSize: 12),
              ),
              Row(
                children: [
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _settings = _settings.copyWith(repeatDays: ['Mon', 'Wed', 'Fri']);
                      });
                    },
                    child: Text('Mon-Wed-Fri', style: TextStyle(color: orangeAccent, fontSize: 11)),
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        if (_settings.repeatDays.length == 7) {
                          _settings = _settings.copyWith(repeatDays: []);
                        } else {
                          _settings = _settings.copyWith(repeatDays: List.from(allDays));
                        }
                      });
                    },
                    child: Text(
                      _settings.repeatDays.length == 7 ? 'Clear' : 'All',
                      style: TextStyle(color: orangeAccent, fontSize: 11),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: allDays.map((day) {
              final isSelected = selectedDays.contains(day);
              return FilterChip(
                label: Text(day),
                selected: isSelected,
                selectedColor: orangeAccent.withValues(alpha: 0.2),
                checkmarkColor: orangeAccent,
                labelStyle: TextStyle(
                  color: isSelected ? orangeAccent : Colors.grey,
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
                onSelected: (selected) {
                  setState(() {
                    if (selected) {
                      selectedDays.add(day);
                    } else {
                      selectedDays.remove(day);
                    }
                    _settings = _settings.copyWith(repeatDays: selectedDays);
                  });
                },
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildMotivationalCard(
    bool isDark,
    Color cardColor,
    Color textColor,
    Color subtextColor,
    Color orangeAccent,
  ) {
    final titleController = TextEditingController(text: _settings.notificationTitle);
    final msgController = TextEditingController(text: _settings.notificationMessage);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.grey[200]!,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Quick Motivational Presets',
            style: TextStyle(color: textColor, fontSize: 13, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Column(
            children: _motivationalPresets.map((preset) {
              final isSelected = _settings.notificationTitle == preset['title'];
              return GestureDetector(
                onTap: () {
                  setState(() {
                    _settings = _settings.copyWith(
                      notificationTitle: preset['title']!,
                      notificationMessage: preset['message']!,
                    );
                  });
                },
                child: Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? orangeAccent.withValues(alpha: 0.12)
                        : (isDark ? const Color(0xFF0F172A) : Colors.grey[100]),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected ? orangeAccent : Colors.transparent,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isSelected ? Icons.check_circle_rounded : Icons.local_fire_department_rounded,
                        color: orangeAccent,
                        size: 18,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              preset['title']!,
                              style: TextStyle(
                                color: textColor,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              preset['message']!,
                              style: TextStyle(color: subtextColor, fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          Text('Custom Notification Title', style: TextStyle(color: subtextColor, fontSize: 12)),
          const SizedBox(height: 4),
          TextField(
            controller: titleController,
            onChanged: (val) {
              _settings = _settings.copyWith(notificationTitle: val);
            },
            decoration: InputDecoration(
              hintText: 'e.g. 🏋️ Ready for today\'s workout?',
              filled: true,
              fillColor: isDark ? const Color(0xFF0F172A) : Colors.grey[100],
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            ),
          ),
          const SizedBox(height: 10),
          Text('Custom Notification Message', style: TextStyle(color: subtextColor, fontSize: 12)),
          const SizedBox(height: 4),
          TextField(
            controller: msgController,
            onChanged: (val) {
              _settings = _settings.copyWith(notificationMessage: val);
            },
            decoration: InputDecoration(
              hintText: 'e.g. Let\'s move!',
              filled: true,
              fillColor: isDark ? const Color(0xFF0F172A) : Colors.grey[100],
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrePostCard(
    bool isDark,
    Color cardColor,
    Color textColor,
    Color subtextColor,
    Color orangeAccent,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.grey[200]!,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Nutrition Boost Reminders',
            style: TextStyle(color: textColor, fontSize: 14, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.bolt_rounded, color: Colors.amber, size: 20),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Pre-Workout Prep Alert',
                          style: TextStyle(color: textColor, fontSize: 13, fontWeight: FontWeight.w600)),
                      Text('Carb & energy prompt 30m before session',
                          style: TextStyle(color: subtextColor, fontSize: 11)),
                    ],
                  ),
                ],
              ),
              Switch(
                value: _settings.preWorkoutAlert,
                activeColor: orangeAccent,
                onChanged: (val) {
                  setState(() {
                    _settings = _settings.copyWith(preWorkoutAlert: val);
                  });
                },
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Divider(height: 1, thickness: 0.5),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.fitness_center_rounded, color: Color(0xFF10B981), size: 20),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Post-Workout Recovery Alert',
                          style: TextStyle(color: textColor, fontSize: 13, fontWeight: FontWeight.w600)),
                      Text('Protein refuel & log reminder 30m after',
                          style: TextStyle(color: subtextColor, fontSize: 11)),
                    ],
                  ),
                ],
              ),
              Switch(
                value: _settings.postWorkoutAlert,
                activeColor: orangeAccent,
                onChanged: (val) {
                  setState(() {
                    _settings = _settings.copyWith(postWorkoutAlert: val);
                  });
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}
