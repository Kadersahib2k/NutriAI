import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/ai_settings_model.dart';

class AISettingsController extends ChangeNotifier {
  static final AISettingsController _instance = AISettingsController._internal();
  factory AISettingsController() => _instance;
  AISettingsController._internal();

  AISettingsModel _settings = AISettingsModel();
  bool _isLoading = false;

  AISettingsModel get settings => _settings;
  bool get isLoading => _isLoading;

  Future<void> init(String userId) async {
    _isLoading = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      final style = prefs.getString('ai_response_style') ?? 'Encouraging & Friendly';
      final notifications = prefs.getBool('ai_meal_notifications') ?? true;
      final suggestions = prefs.getBool('ai_auto_suggestions') ?? true;
      final saveHistory = prefs.getBool('ai_save_chat_history') ?? true;
      final lang = prefs.getString('ai_preferred_language') ?? 'English';

      _settings = AISettingsModel(
        aiResponseStyle: style,
        dailyMealPlanNotifications: notifications,
        autoMealSuggestions: suggestions,
        saveChatHistory: saveHistory,
        preferredLanguage: lang,
      );

      // Try fetching from Firestore if available
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('settings')
          .doc('ai_settings')
          .get();

      if (doc.exists && doc.data() != null) {
        _settings = AISettingsModel.fromMap(doc.data()!);
      }
    } catch (_) {}

    _isLoading = false;
    notifyListeners();
  }

  Future<void> updateSettings(String userId, AISettingsModel newSettings) async {
    _settings = newSettings;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('ai_response_style', newSettings.aiResponseStyle);
      await prefs.setBool('ai_meal_notifications', newSettings.dailyMealPlanNotifications);
      await prefs.setBool('ai_auto_suggestions', newSettings.autoMealSuggestions);
      await prefs.setBool('ai_save_chat_history', newSettings.saveChatHistory);
      await prefs.setString('ai_preferred_language', newSettings.preferredLanguage);

      await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('settings')
          .doc('ai_settings')
          .set(newSettings.toMap());
    } catch (_) {}
  }
}

final aiSettingsController = AISettingsController();
