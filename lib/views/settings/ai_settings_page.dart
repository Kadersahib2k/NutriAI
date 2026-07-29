import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../controllers/ai_settings_controller.dart';
import '../../controllers/auth_controller.dart';
import '../../models/ai_settings_model.dart';

class AISettingsPage extends StatefulWidget {
  const AISettingsPage({super.key});

  @override
  State<AISettingsPage> createState() => _AISettingsPageState();
}

class _AISettingsPageState extends State<AISettingsPage> {
  late AISettingsModel _currentSettings;

  final List<String> _responseStyles = [
    'Encouraging & Friendly',
    'Concise & Direct',
    'Scientific & Detailed',
  ];

  final List<String> _languages = [
    'English',
    'Spanish',
    'French',
    'German',
    'Hindi',
    'Arabic',
  ];

  @override
  void initState() {
    super.initState();
    _currentSettings = aiSettingsController.settings;
    final uid = authController.user?.uid;
    if (uid != null) {
      aiSettingsController.init(uid).then((_) {
        if (mounted) {
          setState(() {
            _currentSettings = aiSettingsController.settings;
          });
        }
      });
    }
  }

  Future<void> _saveSettings() async {
    final uid = authController.user?.uid;
    if (uid != null) {
      await aiSettingsController.updateSettings(uid, _currentSettings);
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
              SizedBox(width: 8),
              Text('AI Settings updated successfully!'),
            ],
          ),
          backgroundColor: AppColors.primaryGreen,
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        title: Text(
          'AI Coach Settings',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Section 1: AI Response Style
            _buildSectionHeader('AI Personality & Tone', Icons.psychology_rounded, isDark),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark ? AppColors.cardDark : AppColors.cardLight,
                borderRadius: BorderRadius.circular(20),
                boxShadow: isDark ? AppColors.shadowDark : AppColors.shadowLight,
                border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('AI Response Style', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(
                    'Select how your AI Coach communicates nutrition advice and answers.',
                    style: TextStyle(fontSize: 12, color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: _currentSettings.aiResponseStyle,
                    decoration: InputDecoration(
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    ),
                    items: _responseStyles.map((style) {
                      return DropdownMenuItem(value: style, child: Text(style, style: const TextStyle(fontSize: 13)));
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setState(() {
                          _currentSettings = _currentSettings.copyWith(aiResponseStyle: val);
                        });
                      }
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Section 2: Notifications & Suggestions
            _buildSectionHeader('Automation & Notifications', Icons.notifications_active_rounded, isDark),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: isDark ? AppColors.cardDark : AppColors.cardLight,
                borderRadius: BorderRadius.circular(20),
                boxShadow: isDark ? AppColors.shadowDark : AppColors.shadowLight,
                border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
              ),
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text('Daily Meal Plan Notifications', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                    subtitle: const Text('Receive daily AI meal plan reminders & workout nutrition tips', style: TextStyle(fontSize: 11)),
                    activeColor: AppColors.primaryGreen,
                    value: _currentSettings.dailyMealPlanNotifications,
                    onChanged: (val) {
                      setState(() {
                        _currentSettings = _currentSettings.copyWith(dailyMealPlanNotifications: val);
                      });
                    },
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    title: const Text('Auto Meal Suggestions', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                    subtitle: const Text('Automatically suggest goal-tailored healthy swaps after logging meals', style: TextStyle(fontSize: 11)),
                    activeColor: AppColors.primaryGreen,
                    value: _currentSettings.autoMealSuggestions,
                    onChanged: (val) {
                      setState(() {
                        _currentSettings = _currentSettings.copyWith(autoMealSuggestions: val);
                      });
                    },
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    title: const Text('Save Chat History', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                    subtitle: const Text('Store chat conversations in Firestore for search & continuation', style: TextStyle(fontSize: 11)),
                    activeColor: AppColors.primaryGreen,
                    value: _currentSettings.saveChatHistory,
                    onChanged: (val) {
                      setState(() {
                        _currentSettings = _currentSettings.copyWith(saveChatHistory: val);
                      });
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Section 3: Preferred Language Architecture
            _buildSectionHeader('Language & Localization', Icons.translate_rounded, isDark),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark ? AppColors.cardDark : AppColors.cardLight,
                borderRadius: BorderRadius.circular(20),
                boxShadow: isDark ? AppColors.shadowDark : AppColors.shadowLight,
                border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Preferred Language', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(
                    'Multi-language architecture for AI responses and prompt templates.',
                    style: TextStyle(fontSize: 12, color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: _currentSettings.preferredLanguage,
                    decoration: InputDecoration(
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    ),
                    items: _languages.map((lang) {
                      return DropdownMenuItem(value: lang, child: Text(lang, style: const TextStyle(fontSize: 13)));
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setState(() {
                          _currentSettings = _currentSettings.copyWith(preferredLanguage: val);
                        });
                      }
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 28),

            // Save Settings Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _saveSettings,
                icon: const Icon(Icons.save_rounded, color: Colors.white),
                label: const Text('Save Settings', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryGreen,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
              ),
            ),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon, bool isDark) {
    return Row(
      children: [
        Icon(icon, color: AppColors.primaryGreen, size: 20),
        const SizedBox(width: 8),
        Text(
          title,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
          ),
        ),
      ],
    );
  }
}
