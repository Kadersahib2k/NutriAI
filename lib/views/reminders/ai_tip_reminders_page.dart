import 'package:go_router/go_router.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../controllers/dashboard_controller.dart';
import '../../models/ai_motivation_settings.dart';
import '../../services/ai_motivation_engine.dart';
import '../../services/notification_service.dart';

class AITipRemindersPage extends StatefulWidget {
  const AITipRemindersPage({super.key});

  @override
  State<AITipRemindersPage> createState() => _AITipRemindersPageState();
}

class _AITipRemindersPageState extends State<AITipRemindersPage> {
  AIMotivationSettings _settings = AIMotivationSettings.defaultSettings();
  bool _isLoading = true;

  final DashboardController _dashboardController = DashboardController();

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = prefs.getString('nutri_ai_ai_motivation_settings');
      if (jsonString != null && jsonString.isNotEmpty) {
        final Map<String, dynamic> jsonMap = jsonDecode(jsonString);
        _settings = AIMotivationSettings.fromJson(jsonMap);
      } else {
        _settings = AIMotivationSettings.defaultSettings();
      }
    } catch (e) {
      debugPrint('AITipRemindersPage: Error loading settings - $e');
      _settings = AIMotivationSettings.defaultSettings();
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _saveSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('nutri_ai_ai_motivation_settings', jsonEncode(_settings.toJson()));

      if (_settings.enabled) {
        final currentMotivation = AIMotivationEngine.instance.generateMotivation(_dashboardController);

        await NotificationService.instance.scheduleNotification(
          id: 5551,
          title: currentMotivation.title,
          body: currentMotivation.message,
          categoryId: 'ai_tips',
          time: _settings.deliveryTime,
          repeatDays: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
          targetRoute: '/ai-chat',
        );
      } else {
        await NotificationService.instance.cancelCategoryReminders('ai_tips');
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('AI Motivation notification settings saved!'),
            backgroundColor: Color(0xFF06B6D4),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      debugPrint('AITipRemindersPage: Error saving settings - $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final backgroundColor = isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);
    final cardColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final subtextColor = isDark ? Colors.grey[400]! : const Color(0xFF64748B);
    const cyanAccent = Color(0xFF06B6D4);

    final activeMotivation = AIMotivationEngine.instance.generateMotivation(_dashboardController);
    final allSampleMotivations = AIMotivationEngine.instance.generateAllActiveMotivations(_dashboardController);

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
          'AI Motivation Alerts',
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
          ? const Center(child: CircularProgressIndicator(color: cyanAccent))
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Master Card
                  _buildMasterCard(isDark, cardColor, textColor, subtextColor, cyanAccent),
                  const SizedBox(height: 20),

                  // Live Preview Card
                  _buildSectionHeader('Live Generated AI Motivation', textColor),
                  const SizedBox(height: 10),
                  _buildLivePreviewCard(activeMotivation, isDark, cardColor, textColor, subtextColor, cyanAccent),
                  const SizedBox(height: 20),

                  // Rule Samples
                  _buildSectionHeader('Rule-Based Alert Examples', textColor),
                  const SizedBox(height: 10),
                  _buildSampleCards(allSampleMotivations, isDark, cardColor, textColor, subtextColor, cyanAccent),
                  const SizedBox(height: 20),

                  // Rule Toggles
                  _buildSectionHeader('Motivation Rule Toggles', textColor),
                  const SizedBox(height: 10),
                  _buildRuleTogglesCard(isDark, cardColor, textColor, subtextColor, cyanAccent),
                  const SizedBox(height: 20),

                  // Delivery Time Card
                  _buildSectionHeader('Delivery Time', textColor),
                  const SizedBox(height: 10),
                  _buildTimeCard(isDark, cardColor, textColor, subtextColor, cyanAccent),
                  const SizedBox(height: 28),

                  // Save Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _saveSettings,
                      icon: const Icon(Icons.save_rounded, size: 20),
                      label: const Text(
                        'Save AI Motivation Settings',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: cyanAccent,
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
    Color cyanAccent,
  ) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _settings.enabled
              ? cyanAccent.withValues(alpha: 0.3)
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
                    ? [cyanAccent, const Color(0xFF0284C7)]
                    : [Colors.grey[500]!, Colors.grey[600]!],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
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
                  'AI Motivation Notifications',
                  style: TextStyle(
                    color: textColor,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _settings.enabled ? 'Rule-based smart motivational prompts' : 'AI motivation alerts paused',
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
            activeColor: cyanAccent,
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

  Widget _buildLivePreviewCard(
    AIMotivationMessage motivation,
    bool isDark,
    Color cardColor,
    Color textColor,
    Color subtextColor,
    Color cyanAccent,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            cyanAccent.withValues(alpha: 0.15),
            const Color(0xFF0284C7).withValues(alpha: 0.08),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: cyanAccent.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: cyanAccent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.bolt_rounded, color: Colors.white, size: 12),
                    SizedBox(width: 4),
                    Text(
                      'REAL-TIME RULE EVALUATION',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                'Next at ${_settings.deliveryTime}',
                style: TextStyle(color: cyanAccent, fontSize: 11, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            motivation.title,
            style: TextStyle(
              color: textColor,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            motivation.message,
            style: TextStyle(
              color: subtextColor,
              fontSize: 13,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSampleCards(
    List<AIMotivationMessage> samples,
    bool isDark,
    Color cardColor,
    Color textColor,
    Color subtextColor,
    Color cyanAccent,
  ) {
    return Column(
      children: samples.map((sample) {
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.grey[200]!,
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: cyanAccent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  _getCategoryIcon(sample.category),
                  color: cyanAccent,
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      sample.title,
                      style: TextStyle(color: textColor, fontSize: 13, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      sample.message,
                      style: TextStyle(color: subtextColor, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildRuleTogglesCard(
    bool isDark,
    Color cardColor,
    Color textColor,
    Color subtextColor,
    Color cyanAccent,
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
        children: [
          _buildToggleRow(
            title: '🔥 Streak Milestones',
            subtitle: 'e.g. "You\'ve logged meals for 5 days! Keep going!"',
            value: _settings.enableStreakAlerts,
            cyanAccent: cyanAccent,
            textColor: textColor,
            subtextColor: subtextColor,
            onChanged: (val) => setState(() => _settings = _settings.copyWith(enableStreakAlerts: val)),
          ),
          const Divider(height: 16),
          _buildToggleRow(
            title: '💧 Yesterday\'s Hydration Recap',
            subtitle: 'e.g. "Excellent hydration yesterday! Let\'s do it again today."',
            value: _settings.enableHydrationAlerts,
            cyanAccent: cyanAccent,
            textColor: textColor,
            subtextColor: subtextColor,
            onChanged: (val) => setState(() => _settings = _settings.copyWith(enableHydrationAlerts: val)),
          ),
          const Divider(height: 16),
          _buildToggleRow(
            title: '🏋️ Workout Goal Nudges',
            subtitle: 'e.g. "Only 15 minutes left to reach today\'s workout goal."',
            value: _settings.enableWorkoutGoalNudges,
            cyanAccent: cyanAccent,
            textColor: textColor,
            subtextColor: subtextColor,
            onChanged: (val) => setState(() => _settings = _settings.copyWith(enableWorkoutGoalNudges: val)),
          ),
          const Divider(height: 16),
          _buildToggleRow(
            title: '🥗 Calorie & Macro Target Nudges',
            subtitle: 'e.g. "You\'re 200 kcal away from your target goal."',
            value: _settings.enableCalorieNudges,
            cyanAccent: cyanAccent,
            textColor: textColor,
            subtextColor: subtextColor,
            onChanged: (val) => setState(() => _settings = _settings.copyWith(enableCalorieNudges: val)),
          ),
        ],
      ),
    );
  }

  Widget _buildToggleRow({
    required String title,
    required String subtitle,
    required bool value,
    required Color cyanAccent,
    required Color textColor,
    required Color subtextColor,
    required ValueChanged<bool> onChanged,
  }) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: TextStyle(color: textColor, fontSize: 13, fontWeight: FontWeight.bold)),
              const SizedBox(height: 2),
              Text(subtitle, style: TextStyle(color: subtextColor, fontSize: 11)),
            ],
          ),
        ),
        Switch(
          value: value,
          activeColor: cyanAccent,
          onChanged: onChanged,
        ),
      ],
    );
  }

  Widget _buildTimeCard(
    bool isDark,
    Color cardColor,
    Color textColor,
    Color subtextColor,
    Color cyanAccent,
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
              Text('Preferred Delivery Time', style: TextStyle(color: textColor, fontSize: 14, fontWeight: FontWeight.bold)),
              const SizedBox(height: 2),
              Text('Receive daily AI motivational prompt', style: TextStyle(color: subtextColor, fontSize: 11)),
            ],
          ),
          InkWell(
            onTap: () async {
              final picked = await showTimePicker(
                context: context,
                initialTime: const TimeOfDay(hour: 9, minute: 0),
              );
              if (picked != null && mounted) {
                setState(() {
                  _settings = _settings.copyWith(deliveryTime: picked.format(context));
                });
              }
            },
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: cyanAccent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(Icons.access_time_rounded, size: 16, color: cyanAccent),
                  const SizedBox(width: 6),
                  Text(
                    _settings.deliveryTime,
                    style: TextStyle(
                      color: cyanAccent,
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

  IconData _getCategoryIcon(String cat) {
    switch (cat) {
      case 'streak':
        return Icons.local_fire_department_rounded;
      case 'hydration':
        return Icons.opacity_rounded;
      case 'workout':
        return Icons.fitness_center_rounded;
      case 'calories':
        return Icons.restaurant_rounded;
      default:
        return Icons.auto_awesome_rounded;
    }
  }
}
