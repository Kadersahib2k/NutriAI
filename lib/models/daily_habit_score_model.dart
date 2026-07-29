class DailyHabitScoreModel {
  final bool mealsLogged;
  final bool waterGoalMet;
  final bool workoutLogged;
  final bool weightLogged;
  final bool aiCoachUsed;

  DailyHabitScoreModel({
    required this.mealsLogged,
    required this.waterGoalMet,
    required this.workoutLogged,
    required this.weightLogged,
    required this.aiCoachUsed,
  });

  int get mealsScore => mealsLogged ? 20 : 0;
  int get waterScore => waterGoalMet ? 20 : 0;
  int get workoutScore => workoutLogged ? 20 : 0;
  int get weightScore => weightLogged ? 20 : 0;
  int get aiCoachScore => aiCoachUsed ? 20 : 0;

  int get totalScore => mealsScore + waterScore + workoutScore + weightScore + aiCoachScore;
  double get circularProgress => totalScore / 100.0;

  String get scoreGrade {
    if (totalScore == 100) return 'Perfect 💯';
    if (totalScore >= 80) return 'Great Job 🌟';
    if (totalScore >= 60) return 'Good Progress 👍';
    if (totalScore >= 40) return 'Keep Going 💪';
    return 'Start Log Today 🚀';
  }

  DailyHabitScoreModel copyWith({
    bool? mealsLogged,
    bool? waterGoalMet,
    bool? workoutLogged,
    bool? weightLogged,
    bool? aiCoachUsed,
  }) {
    return DailyHabitScoreModel(
      mealsLogged: mealsLogged ?? this.mealsLogged,
      waterGoalMet: waterGoalMet ?? this.waterGoalMet,
      workoutLogged: workoutLogged ?? this.workoutLogged,
      weightLogged: weightLogged ?? this.weightLogged,
      aiCoachUsed: aiCoachUsed ?? this.aiCoachUsed,
    );
  }

  factory DailyHabitScoreModel.defaultScore() {
    return DailyHabitScoreModel(
      mealsLogged: true,
      waterGoalMet: true,
      workoutLogged: true,
      weightLogged: false,
      aiCoachUsed: true,
    );
  }

  factory DailyHabitScoreModel.fromJson(Map<String, dynamic> json) {
    return DailyHabitScoreModel(
      mealsLogged: json['mealsLogged'] as bool? ?? true,
      waterGoalMet: json['waterGoalMet'] as bool? ?? true,
      workoutLogged: json['workoutLogged'] as bool? ?? true,
      weightLogged: json['weightLogged'] as bool? ?? false,
      aiCoachUsed: json['aiCoachUsed'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'mealsLogged': mealsLogged,
      'waterGoalMet': waterGoalMet,
      'workoutLogged': workoutLogged,
      'weightLogged': weightLogged,
      'aiCoachUsed': aiCoachUsed,
    };
  }
}
