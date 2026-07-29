import 'package:go_router/go_router.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/weight_reminder_model.dart';
import '../../services/notification_service.dart';

class WeightRemindersPage extends StatefulWidget {
  const WeightRemindersPage({super.key});

  @override
  State<WeightRemindersPage> createState() => _WeightRemindersPageState();
}

class _WeightRemindersPageState extends State<WeightRemindersPage> {
  WeightReminderModel _settings = WeightReminderModel.defaultSettings();
  bool _isLoading = true;

  final List<String> _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = prefs.getString('nutri_ai_weight_reminder');
      if (jsonString != null && jsonString.isNotEmpty) {
        final Map<String, dynamic> jsonMap = jsonDecode(jsonString);
        _settings = WeightReminderModel.fromJson(jsonMap);
      } else {
        _settings = WeightReminderModel.defaultSettings();
      }
    } catch (e) {
      debugPrint('WeightRemindersPage: Error loading settings - $e');
      _settings = WeightReminderModel.defaultSettings();
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _saveSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('nutri_ai_weight_reminder', jsonEncode(_settings.toJson()));

      if (_settings.enabled) {
        List<String> repeatDays = [];
        if (_settings.frequency == WeightReminderFrequency.daily) {
          repeatDays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
        } else if (_settings.frequency == WeightReminderFrequency.weekly) {
          repeatDays = [_settings.weeklyDay];
        } else {
          repeatDays = ['Day ${_settings.monthlyDay}'];
        }

        await NotificationService.instance.scheduleNotification(
          id: 6661,
          title: _settings.notificationTitle,
          body: _settings.notificationMessage,
          categoryId: 'weightCheck',
          time: '${_settings.time} (${_settings.frequencyText})',
          repeatDays: repeatDays,
          targetRoute: '/progress',
        );
      } else {
        await NotificationService.instance.cancelCategoryReminders('weightCheck');
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Weight check reminder settings saved!'),
            backgroundColor: Color(0xFF8B5CF6),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      debugPrint('WeightRemindersPage: Error saving settings - $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final backgroundColor = isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);
    final cardColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final subtextColor = isDark ? Colors.grey[400]! : const Color(0xFF64748B);
    const purpleAccent = Color(0xFF8B5CF6);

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
          'Weight Check Reminders',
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
          ? const Center(child: CircularProgressIndicator(color: purpleAccent))
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Master Card
                  _buildMasterCard(isDark, cardColor, textColor, subtextColor, purpleAccent),
                  const SizedBox(height: 20),

                  // 1. Frequency Selection Card
                  _buildSectionHeader('Reminder Frequency', textColor),
                  const SizedBox(height: 10),
                  _buildFrequencyCard(isDark, cardColor, textColor, subtextColor, purpleAccent),
                  const SizedBox(height: 20),

                  // 2. Scheduled Time Card
                  _buildSectionHeader('Weigh-in Time', textColor),
                  const SizedBox(height: 10),
                  _buildTimeCard(isDark, cardColor, textColor, subtextColor, purpleAccent),
                  const SizedBox(height: 20),

                  // 3. Notification Message Customization
                  _buildSectionHeader('Notification Text', textColor),
                  const SizedBox(height: 10),
                  _buildMessageCard(isDark, cardColor, textColor, subtextColor, purpleAccent),
                  const SizedBox(height: 28),

                  // Save Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _saveSettings,
                      icon: const Icon(Icons.save_rounded, size: 20),
                      label: const Text(
                        'Save Weight Reminders',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: purpleAccent,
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
    Color purpleAccent,
  ) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _settings.enabled
              ? purpleAccent.withValues(alpha: 0.3)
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
                    ? [purpleAccent, const Color(0xFF7C3AED)]
                    : [Colors.grey[500]!, Colors.grey[600]!],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.monitor_weight_rounded,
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
                  'Weight Check Reminders',
                  style: TextStyle(
                    color: textColor,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _settings.enabled ? _settings.frequencyText : 'Weight check alerts paused',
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
            activeColor: purpleAccent,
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

  Widget _buildFrequencyCard(
    bool isDark,
    Color cardColor,
    Color textColor,
    Color subtextColor,
    Color purpleAccent,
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
            'Choose how often you want to track your weight:',
            style: TextStyle(color: subtextColor, fontSize: 12),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _buildFrequencyOption(
                type: WeightReminderFrequency.daily,
                label: 'Daily',
                icon: Icons.wb_sunny_rounded,
                isDark: isDark,
                textColor: textColor,
                purpleAccent: purpleAccent,
              ),
              const SizedBox(width: 8),
              _buildFrequencyOption(
                type: WeightReminderFrequency.weekly,
                label: 'Weekly',
                icon: Icons.calendar_view_week_rounded,
                isDark: isDark,
                textColor: textColor,
                purpleAccent: purpleAccent,
              ),
              const SizedBox(width: 8),
              _buildFrequencyOption(
                type: WeightReminderFrequency.monthly,
                label: 'Monthly',
                icon: Icons.calendar_month_rounded,
                isDark: isDark,
                textColor: textColor,
                purpleAccent: purpleAccent,
              ),
            ],
          ),
          if (_settings.frequency == WeightReminderFrequency.weekly) ...[
            const SizedBox(height: 14),
            Text('Select Weekly Weigh-in Day:', style: TextStyle(color: subtextColor, fontSize: 12)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              children: _weekdays.map((day) {
                final isSelected = _settings.weeklyDay == day;
                return ChoiceChip(
                  label: Text(day),
                  selected: isSelected,
                  selectedColor: purpleAccent.withValues(alpha: 0.2),
                  labelStyle: TextStyle(
                    color: isSelected ? purpleAccent : Colors.grey,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    fontSize: 12,
                  ),
                  onSelected: (selected) {
                    if (selected) {
                      setState(() {
                        _settings = _settings.copyWith(weeklyDay: day);
                      });
                    }
                  },
                );
              }).toList(),
            ),
          ],
          if (_settings.frequency == WeightReminderFrequency.monthly) ...[
            const SizedBox(height: 14),
            Text('Select Day of the Month:', style: TextStyle(color: subtextColor, fontSize: 12)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              children: [1, 5, 10, 15, 20, 25, 30].map((dayNum) {
                final isSelected = _settings.monthlyDay == dayNum;
                return ChoiceChip(
                  label: Text('Day $dayNum'),
                  selected: isSelected,
                  selectedColor: purpleAccent.withValues(alpha: 0.2),
                  labelStyle: TextStyle(
                    color: isSelected ? purpleAccent : Colors.grey,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    fontSize: 12,
                  ),
                  onSelected: (selected) {
                    if (selected) {
                      setState(() {
                        _settings = _settings.copyWith(monthlyDay: dayNum);
                      });
                    }
                  },
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFrequencyOption({
    required WeightReminderFrequency type,
    required String label,
    required IconData icon,
    required bool isDark,
    required Color textColor,
    required Color purpleAccent,
  }) {
    final isSelected = _settings.frequency == type;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _settings = _settings.copyWith(frequency: type);
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: isSelected ? purpleAccent.withValues(alpha: 0.15) : (isDark ? const Color(0xFF0F172A) : Colors.grey[100]),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected ? purpleAccent : Colors.transparent,
              width: 1.5,
            ),
          ),
          child: Column(
            children: [
              Icon(icon, color: isSelected ? purpleAccent : Colors.grey, size: 20),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  color: isSelected ? purpleAccent : textColor,
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTimeCard(
    bool isDark,
    Color cardColor,
    Color textColor,
    Color subtextColor,
    Color purpleAccent,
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
              Text('Morning Weigh-in Time',
                  style: TextStyle(color: textColor, fontSize: 14, fontWeight: FontWeight.bold)),
              const SizedBox(height: 2),
              Text('Morning before breakfast is recommended',
                  style: TextStyle(color: subtextColor, fontSize: 11)),
            ],
          ),
          InkWell(
            onTap: () async {
              final picked = await showTimePicker(
                context: context,
                initialTime: const TimeOfDay(hour: 7, minute: 30),
              );
              if (picked != null && mounted) {
                setState(() {
                  _settings = _settings.copyWith(time: picked.format(context));
                });
              }
            },
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: purpleAccent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(Icons.access_time_rounded, size: 16, color: purpleAccent),
                  const SizedBox(width: 6),
                  Text(
                    _settings.time,
                    style: TextStyle(
                      color: purpleAccent,
                      fontSize: 13,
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

  Widget _buildMessageCard(
    bool isDark,
    Color cardColor,
    Color textColor,
    Color subtextColor,
    Color purpleAccent,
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
          Text('Custom Alert Title', style: TextStyle(color: subtextColor, fontSize: 12)),
          const SizedBox(height: 4),
          TextField(
            controller: titleController,
            onChanged: (val) {
              _settings = _settings.copyWith(notificationTitle: val);
            },
            decoration: InputDecoration(
              hintText: 'e.g. ⚖️ Time to record today\'s weight.',
              filled: true,
              fillColor: isDark ? const Color(0xFF0F172A) : Colors.grey[100],
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            ),
          ),
          const SizedBox(height: 12),
          Text('Custom Alert Message', style: TextStyle(color: subtextColor, fontSize: 12)),
          const SizedBox(height: 4),
          TextField(
            controller: msgController,
            onChanged: (val) {
              _settings = _settings.copyWith(notificationMessage: val);
            },
            decoration: InputDecoration(
              hintText: 'e.g. Keep track of your body progress.',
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
}
