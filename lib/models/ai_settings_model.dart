class AISettingsModel {
  final String aiResponseStyle;
  final bool dailyMealPlanNotifications;
  final bool autoMealSuggestions;
  final bool saveChatHistory;
  final String preferredLanguage;

  AISettingsModel({
    this.aiResponseStyle = 'Encouraging & Friendly',
    this.dailyMealPlanNotifications = true,
    this.autoMealSuggestions = true,
    this.saveChatHistory = true,
    this.preferredLanguage = 'English',
  });

  AISettingsModel copyWith({
    String? aiResponseStyle,
    bool? dailyMealPlanNotifications,
    bool? autoMealSuggestions,
    bool? saveChatHistory,
    String? preferredLanguage,
  }) {
    return AISettingsModel(
      aiResponseStyle: aiResponseStyle ?? this.aiResponseStyle,
      dailyMealPlanNotifications: dailyMealPlanNotifications ?? this.dailyMealPlanNotifications,
      autoMealSuggestions: autoMealSuggestions ?? this.autoMealSuggestions,
      saveChatHistory: saveChatHistory ?? this.saveChatHistory,
      preferredLanguage: preferredLanguage ?? this.preferredLanguage,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'aiResponseStyle': aiResponseStyle,
      'dailyMealPlanNotifications': dailyMealPlanNotifications,
      'autoMealSuggestions': autoMealSuggestions,
      'saveChatHistory': saveChatHistory,
      'preferredLanguage': preferredLanguage,
    };
  }

  factory AISettingsModel.fromMap(Map<String, dynamic> map) {
    return AISettingsModel(
      aiResponseStyle: map['aiResponseStyle'] ?? 'Encouraging & Friendly',
      dailyMealPlanNotifications: map['dailyMealPlanNotifications'] ?? true,
      autoMealSuggestions: map['autoMealSuggestions'] ?? true,
      saveChatHistory: map['saveChatHistory'] ?? true,
      preferredLanguage: map['preferredLanguage'] ?? 'English',
    );
  }
}
