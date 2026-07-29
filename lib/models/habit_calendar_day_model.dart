class HabitCalendarDay {
  final DateTime date;
  final bool mealsLogged;
  final bool waterGoalMet;
  final bool workoutLogged;
  final bool weightLogged;
  final bool aiCoachUsed;
  final int habitScore; // 0 to 100

  HabitCalendarDay({
    required this.date,
    required this.mealsLogged,
    required this.waterGoalMet,
    required this.workoutLogged,
    required this.weightLogged,
    required this.aiCoachUsed,
    required this.habitScore,
  });

  String get dateString => date.toIso8601String().split('T').first;

  HabitCalendarDay copyWith({
    bool? mealsLogged,
    bool? waterGoalMet,
    bool? workoutLogged,
    bool? weightLogged,
    bool? aiCoachUsed,
  }) {
    final newMeals = mealsLogged ?? this.mealsLogged;
    final newWater = waterGoalMet ?? this.waterGoalMet;
    final newWorkout = workoutLogged ?? this.workoutLogged;
    final newWeight = weightLogged ?? this.weightLogged;
    final newAi = aiCoachUsed ?? this.aiCoachUsed;

    final int calculatedScore = (newMeals ? 20 : 0) +
        (newWater ? 20 : 0) +
        (newWorkout ? 20 : 0) +
        (newWeight ? 20 : 0) +
        (newAi ? 20 : 0);

    return HabitCalendarDay(
      date: date,
      mealsLogged: newMeals,
      waterGoalMet: newWater,
      workoutLogged: newWorkout,
      weightLogged: newWeight,
      aiCoachUsed: newAi,
      habitScore: calculatedScore,
    );
  }

  factory HabitCalendarDay.fromJson(Map<String, dynamic> json) {
    final date = DateTime.parse(json['date'] as String);
    final meals = json['mealsLogged'] as bool? ?? false;
    final water = json['waterGoalMet'] as bool? ?? false;
    final workout = json['workoutLogged'] as bool? ?? false;
    final weight = json['weightLogged'] as bool? ?? false;
    final ai = json['aiCoachUsed'] as bool? ?? false;
    final score = json['habitScore'] as int? ??
        ((meals ? 20 : 0) + (water ? 20 : 0) + (workout ? 20 : 0) + (weight ? 20 : 0) + (ai ? 20 : 0));

    return HabitCalendarDay(
      date: date,
      mealsLogged: meals,
      waterGoalMet: water,
      workoutLogged: workout,
      weightLogged: weight,
      aiCoachUsed: ai,
      habitScore: score,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'date': dateString,
      'mealsLogged': mealsLogged,
      'waterGoalMet': waterGoalMet,
      'workoutLogged': workoutLogged,
      'weightLogged': weightLogged,
      'aiCoachUsed': aiCoachUsed,
      'habitScore': habitScore,
    };
  }

  static Map<String, HabitCalendarDay> generateSampleMonthData(DateTime yearMonth) {
    final Map<String, HabitCalendarDay> data = {};
    final daysInMonth = DateTime(yearMonth.year, yearMonth.month + 1, 0).day;

    for (int day = 1; day <= daysInMonth; day++) {
      final date = DateTime(yearMonth.year, yearMonth.month, day);
      final dateStr = date.toIso8601String().split('T').first;

      // Generate realistic habit patterns for sample days
      final bool meals = day % 7 != 0;
      final bool water = day % 5 != 0;
      final bool workout = day % 2 == 1;
      final bool weight = day % 7 == 1; // Weekly weigh-ins
      final bool ai = day % 3 != 0;

      final int score = (meals ? 20 : 0) +
          (water ? 20 : 0) +
          (workout ? 20 : 0) +
          (weight ? 20 : 0) +
          (ai ? 20 : 0);

      data[dateStr] = HabitCalendarDay(
        date: date,
        mealsLogged: meals,
        waterGoalMet: water,
        workoutLogged: workout,
        weightLogged: weight,
        aiCoachUsed: ai,
        habitScore: score,
      );
    }
    return data;
  }
}
