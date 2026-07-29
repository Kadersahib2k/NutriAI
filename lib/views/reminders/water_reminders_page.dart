import 'package:go_router/go_router.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../controllers/dashboard_controller.dart';
import '../../models/smart_water_reminder.dart';
import '../../services/notification_service.dart';

class WaterRemindersPage extends StatefulWidget {
  const WaterRemindersPage({super.key});

  @override
  State<WaterRemindersPage> createState() => _WaterRemindersPageState();
}

class _WaterRemindersPageState extends State<WaterRemindersPage> {
  SmartWaterReminder _settings = SmartWaterReminder.defaultSettings();
  bool _isLoading = true;

  final DashboardController _dashboardController = DashboardController();

  final List<int> _intervalOptions = [30, 60, 120, 180];
  final List<int> _portionOptions = [150, 250, 350, 500];

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = prefs.getString('nutri_ai_smart_water_reminder');
      if (jsonString != null && jsonString.isNotEmpty) {
        final Map<String, dynamic> jsonMap = jsonDecode(jsonString);
        _settings = SmartWaterReminder.fromJson(jsonMap);
      } else {
        _settings = SmartWaterReminder.defaultSettings();
      }
    } catch (e) {
      debugPrint('WaterRemindersPage: Error loading settings - $e');
      _settings = SmartWaterReminder.defaultSettings();
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _saveSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('nutri_ai_smart_water_reminder', jsonEncode(_settings.toJson()));

      if (_settings.enabled) {
        // Calculate if auto-paused today
        final currentMl = _dashboardController.todayWaterLogs.fold(0, (acc, item) => acc + item.amountMl);
        final targetMl = _dashboardController.targetWater;
        final bool isGoalDone = _settings.isGoalReachedToday(currentMl, targetMl);

        if (isGoalDone && _settings.pauseOnGoalReached) {
          debugPrint('WaterRemindersPage: Goal reached! Silencing water reminders today.');
          await NotificationService.instance.cancelCategoryReminders('water');
        } else {
          await NotificationService.instance.scheduleNotification(
            id: 8881,
            title: 'Hydration Alert',
            body: _settings.customMessage,
            categoryId: 'water',
            time: 'Every ${_settings.intervalText} (${_settings.quietHoursEnabled ? "Quiet: ${_settings.quietHoursStart}-${_settings.quietHoursEnd}" : "Active"})',
            targetRoute: '/water',
          );
        }
      } else {
        await NotificationService.instance.cancelCategoryReminders('water');
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Smart Water Reminder settings saved!'),
            backgroundColor: Color(0xFF3B82F6),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      debugPrint('WaterRemindersPage: Error saving settings - $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final backgroundColor = isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);
    final cardColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final subtextColor = isDark ? Colors.grey[400]! : const Color(0xFF64748B);
    const blueAccent = Color(0xFF3B82F6);

    final currentMl = _dashboardController.todayWaterLogs.fold(0, (acc, item) => acc + item.amountMl);
    final targetMl = _dashboardController.targetWater;
    final bool goalReached = _settings.isGoalReachedToday(currentMl, targetMl);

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
          'Smart Water Reminders',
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
          ? const Center(child: CircularProgressIndicator(color: blueAccent))
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Master Card
                  _buildMasterCard(isDark, cardColor, textColor, subtextColor, blueAccent),
                  const SizedBox(height: 16),

                  // Goal Progress & Status Card
                  _buildGoalStatusCard(currentMl, targetMl, goalReached, isDark, cardColor, textColor, subtextColor, blueAccent),
                  const SizedBox(height: 20),

                  // 1. Configurable Interval Section
                  _buildSectionHeader('Reminder Interval', textColor),
                  const SizedBox(height: 10),
                  _buildIntervalSelector(isDark, cardColor, textColor, subtextColor, blueAccent),
                  const SizedBox(height: 20),

                  // 2. Pause Reminders After Daily Goal Reached
                  _buildGoalPauseCard(isDark, cardColor, textColor, subtextColor, blueAccent),
                  const SizedBox(height: 20),

                  // 3. Optional Quiet Hours Section
                  _buildQuietHoursCard(isDark, cardColor, textColor, subtextColor, blueAccent),
                  const SizedBox(height: 20),

                  // 4. Portion & Custom Message Card
                  _buildMessageCard(isDark, cardColor, textColor, subtextColor, blueAccent),
                  const SizedBox(height: 28),

                  // Save Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _saveSettings,
                      icon: const Icon(Icons.save_rounded, size: 20),
                      label: const Text(
                        'Save Smart Reminders',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: blueAccent,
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
    Color blueAccent,
  ) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _settings.enabled
              ? blueAccent.withValues(alpha: 0.3)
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
                    ? [blueAccent, const Color(0xFF2563EB)]
                    : [Colors.grey[500]!, Colors.grey[600]!],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.water_drop_rounded,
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
                  'Smart Water Reminders',
                  style: TextStyle(
                    color: textColor,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _settings.enabled ? 'Intelligent hydration tracking active' : 'Hydration reminders paused',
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
            activeColor: blueAccent,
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

  Widget _buildGoalStatusCard(
    int currentMl,
    int targetMl,
    bool goalReached,
    bool isDark,
    Color cardColor,
    Color textColor,
    Color subtextColor,
    Color blueAccent,
  ) {
    final percent = targetMl > 0 ? (currentMl / targetMl).clamp(0.0, 1.0) : 0.0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: goalReached
              ? [const Color(0xFF10B981).withValues(alpha: 0.15), const Color(0xFF059669).withValues(alpha: 0.08)]
              : [blueAccent.withValues(alpha: 0.12), const Color(0xFF2563EB).withValues(alpha: 0.05)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: goalReached ? const Color(0xFF10B981).withValues(alpha: 0.3) : blueAccent.withValues(alpha: 0.2),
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
                  Icon(
                    goalReached ? Icons.check_circle_rounded : Icons.opacity_rounded,
                    color: goalReached ? const Color(0xFF10B981) : blueAccent,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    goalReached ? 'Daily Goal Reached! 🎉' : 'Hydration Progress',
                    style: TextStyle(
                      color: textColor,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              Text(
                '$currentMl / $targetMl ml',
                style: TextStyle(
                  color: goalReached ? const Color(0xFF10B981) : blueAccent,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: percent,
              backgroundColor: isDark ? Colors.white10 : Colors.grey[200],
              valueColor: AlwaysStoppedAnimation<Color>(
                goalReached ? const Color(0xFF10B981) : blueAccent,
              ),
              minHeight: 8,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            goalReached && _settings.pauseOnGoalReached
                ? 'Reminders are paused for the rest of today. They will resume automatically tomorrow!'
                : 'Smart reminders will alert you every ${_settings.intervalText} until you hit your goal.',
            style: TextStyle(
              color: subtextColor,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIntervalSelector(
    bool isDark,
    Color cardColor,
    Color textColor,
    Color subtextColor,
    Color blueAccent,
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
            'Select how often you want to receive hydration alerts:',
            style: TextStyle(color: subtextColor, fontSize: 12),
          ),
          const SizedBox(height: 12),
          Row(
            children: _intervalOptions.map((mins) {
              final isSelected = _settings.intervalMinutes == mins;
              final String label = mins < 60 ? '$mins m' : '${mins ~/ 60} h';

              return Expanded(
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      _settings = _settings.copyWith(intervalMinutes: mins);
                    });
                  },
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: isSelected ? blueAccent : (isDark ? const Color(0xFF0F172A) : Colors.grey[100]),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected ? blueAccent : Colors.transparent,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        label,
                        style: TextStyle(
                          color: isSelected ? Colors.white : textColor,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildGoalPauseCard(
    bool isDark,
    Color cardColor,
    Color textColor,
    Color subtextColor,
    Color blueAccent,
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
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF10B981).withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.pause_circle_filled_rounded,
              color: Color(0xFF10B981),
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Auto-Pause on Goal Completion',
                  style: TextStyle(
                    color: textColor,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Pause alerts after reaching daily goal & resume next day automatically.',
                  style: TextStyle(
                    color: subtextColor,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: _settings.pauseOnGoalReached,
            activeColor: const Color(0xFF10B981),
            onChanged: (val) {
              setState(() {
                _settings = _settings.copyWith(pauseOnGoalReached: val);
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildQuietHoursCard(
    bool isDark,
    Color cardColor,
    Color textColor,
    Color subtextColor,
    Color blueAccent,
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
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF6366F1).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.bedtime_rounded,
                  color: Color(0xFF6366F1),
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Optional Quiet Hours',
                      style: TextStyle(
                        color: textColor,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Silence notifications during bedtime or rest hours.',
                      style: TextStyle(
                        color: subtextColor,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: _settings.quietHoursEnabled,
                activeColor: const Color(0xFF6366F1),
                onChanged: (val) {
                  setState(() {
                    _settings = _settings.copyWith(quietHoursEnabled: val);
                  });
                },
              ),
            ],
          ),
          if (_settings.quietHoursEnabled) ...[
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Divider(height: 1, thickness: 0.5),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildTimePickerButton(
                  label: 'Quiet Starts (Bedtime)',
                  timeValue: _settings.quietHoursStart,
                  isDark: isDark,
                  textColor: textColor,
                  blueAccent: blueAccent,
                  onTimePicked: (newTime) {
                    setState(() {
                      _settings = _settings.copyWith(quietHoursStart: newTime);
                    });
                  },
                ),
                _buildTimePickerButton(
                  label: 'Quiet Ends (Wakeup)',
                  timeValue: _settings.quietHoursEnd,
                  isDark: isDark,
                  textColor: textColor,
                  blueAccent: blueAccent,
                  onTimePicked: (newTime) {
                    setState(() {
                      _settings = _settings.copyWith(quietHoursEnd: newTime);
                    });
                  },
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTimePickerButton({
    required String label,
    required String timeValue,
    required bool isDark,
    required Color textColor,
    required Color blueAccent,
    required ValueChanged<String> onTimePicked,
  }) {
    return Column(
      children: [
        Text(label, style: TextStyle(color: Colors.grey[500], fontSize: 11)),
        const SizedBox(height: 6),
        InkWell(
          onTap: () async {
            final picked = await showTimePicker(
              context: context,
              initialTime: const TimeOfDay(hour: 22, minute: 0),
            );
            if (picked != null && mounted) {
              onTimePicked(picked.format(context));
            }
          },
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF0F172A) : Colors.grey[100],
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: blueAccent.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                Icon(Icons.access_time_rounded, size: 14, color: blueAccent),
                const SizedBox(width: 6),
                Text(
                  timeValue,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMessageCard(
    bool isDark,
    Color cardColor,
    Color textColor,
    Color subtextColor,
    Color blueAccent,
  ) {
    final msgController = TextEditingController(text: _settings.customMessage);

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
            'Portion Size & Message',
            style: TextStyle(color: textColor, fontSize: 14, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: _portionOptions.map((ml) {
              final isSelected = _settings.portionSizeMl == ml;
              return GestureDetector(
                onTap: () {
                  setState(() {
                    _settings = _settings.copyWith(
                      portionSizeMl: ml,
                      customMessage: '💧 Drink $ml ml of water to maintain hydration.',
                    );
                  });
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: isSelected ? blueAccent.withValues(alpha: 0.2) : (isDark ? const Color(0xFF0F172A) : Colors.grey[100]),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isSelected ? blueAccent : Colors.transparent,
                    ),
                  ),
                  child: Text(
                    '$ml ml',
                    style: TextStyle(
                      color: isSelected ? blueAccent : textColor,
                      fontSize: 12,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          Text(
            'Custom Notification Text',
            style: TextStyle(color: subtextColor, fontSize: 12),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: msgController,
            onChanged: (val) {
              _settings = _settings.copyWith(customMessage: val);
            },
            decoration: InputDecoration(
              hintText: 'e.g. 💧 Drink 250 ml of water.',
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
