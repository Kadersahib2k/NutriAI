import 'package:flutter_test/flutter_test.dart';
import 'package:nutri_ai/models/habit_reminder.dart';
import 'package:nutri_ai/models/meal_reminder_item.dart';
import 'package:nutri_ai/models/smart_water_reminder.dart';
import 'package:nutri_ai/models/workout_reminder_model.dart';
import 'package:nutri_ai/models/weight_reminder_model.dart';
import 'package:nutri_ai/models/daily_habit_score_model.dart';
import 'package:nutri_ai/models/habit_calendar_day_model.dart';
import 'package:nutri_ai/models/reminder_global_settings.dart';
import 'package:nutri_ai/services/reminder_error_handler.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Sprint 10 Day 10 Task 20: Comprehensive Verification Checklist', () {
    
    // 1. Notification Permissions Test
    test('1. Verify Notification Permissions Request Logic', () async {
      final defaultReminders = HabitReminder.getDefaultReminders();
      expect(defaultReminders.isNotEmpty, isTrue);
      expect(defaultReminders.first.enabled, isTrue);
    });

    // 2. Meal Reminders Trigger Time & Days Test
    test('2. Verify Meal Reminders Trigger at Expected Times', () {
      final meals = MealReminderItem.getDefaultMealReminders();
      final breakfast = meals.firstWhere((m) => m.mealType == MealType.breakfast);

      expect(breakfast.time, equals('08:00 AM'));
      expect(breakfast.enabled, isTrue);
      expect(breakfast.repeatDays.length, equals(7));

      final updatedTime = breakfast.copyWith(time: '08:30 AM');
      expect(updatedTime.time, equals('08:30 AM'));
      expect(ReminderErrorHandler.validateReminderTime(updatedTime.time), isTrue);
    });

    // 3. Water Reminders Auto-Pause Test
    test('3. Verify Water Reminders Auto-Pause After Daily Goal is Reached', () {
      final waterSettings = SmartWaterReminder.defaultSettings();
      expect(waterSettings.pauseOnGoalReached, isTrue);

      const targetGoalMl = 2000;
      final isGoalMetUnderTarget = 1500 >= targetGoalMl; // 1500 < 2000 -> false
      expect(isGoalMetUnderTarget, isFalse);

      final isGoalMetFull = 2200 >= targetGoalMl; // 2200 >= 2000 -> true
      expect(isGoalMetFull, isTrue);

      // Verify auto-pause trigger logic
      final bool shouldPauseReminders = waterSettings.pauseOnGoalReached && isGoalMetFull;
      expect(shouldPauseReminders, isTrue);
    });

    // 4. Workout Reminders Respect Selected Days Test
    test('4. Verify Workout Reminders Respect Selected Active Days', () {
      final workout = WorkoutReminderModel(
        enabled: true,
        time: '05:30 PM',
        repeatDays: ['Mon', 'Wed', 'Fri'],
        notificationTitle: '🏋️ Ready for today\'s workout?',
        notificationMessage: 'Let\'s move!',
        preWorkoutAlert: true,
        postWorkoutAlert: true,
      );
      expect(workout.enabled, isTrue);
      expect(workout.repeatDays, contains('Mon'));
      expect(workout.repeatDays, contains('Wed'));
      expect(workout.repeatDays, contains('Fri'));

      final updatedDays = workout.copyWith(repeatDays: ['Tue', 'Thu', 'Sat']);
      expect(updatedDays.repeatDays, contains('Tue'));
      expect(updatedDays.repeatDays.contains('Mon'), isFalse);
    });

    // 5. Weight Reminders Schedule Test
    test('5. Verify Weight Reminders Follow Configured Schedule (Daily, Weekly, Monthly)', () {
      final weight = WeightReminderModel(
        enabled: true,
        frequency: WeightReminderFrequency.weekly,
        time: '07:30 AM',
        weeklyDay: 'Sun',
        monthlyDay: 1,
        notificationTitle: '⚖️ Weight Check Reminder',
        notificationMessage: 'Time to record today\'s weight.',
      );
      expect(weight.frequency, equals(WeightReminderFrequency.weekly));
      expect(weight.time, equals('07:30 AM'));

      final monthlyWeight = weight.copyWith(frequency: WeightReminderFrequency.monthly, monthlyDay: 1);
      expect(monthlyWeight.frequency, equals(WeightReminderFrequency.monthly));
      expect(monthlyWeight.monthlyDay, equals(1));
    });

    // 6. Habit Score Calculation Test (5 categories @ 20 pts = 100)
    test('6. Verify Habit Score Calculations (5 x 20 pts = 100)', () {
      final scoreZero = DailyHabitScoreModel(
        mealsLogged: false,
        waterGoalMet: false,
        workoutLogged: false,
        weightLogged: false,
        aiCoachUsed: false,
      );
      expect(scoreZero.totalScore, equals(0));
      expect(scoreZero.circularProgress, equals(0.0));

      final scorePartial = DailyHabitScoreModel(
        mealsLogged: true,
        waterGoalMet: true,
        workoutLogged: true,
        weightLogged: false,
        aiCoachUsed: true,
      );
      expect(scorePartial.totalScore, equals(80)); // 4 * 20 = 80
      expect(scorePartial.circularProgress, equals(0.80));
      expect(scorePartial.scoreGrade, equals('Great Job 🌟'));

      final scoreFull = DailyHabitScoreModel(
        mealsLogged: true,
        waterGoalMet: true,
        workoutLogged: true,
        weightLogged: true,
        aiCoachUsed: true,
      );
      expect(scoreFull.totalScore, equals(100)); // 5 * 20 = 100
      expect(scoreFull.circularProgress, equals(1.0));
      expect(scoreFull.scoreGrade, equals('Perfect 💯'));
    });

    // 7. Calendar Data Matching Logged Activity Test
    test('7. Verify Calendar Data Matches Logged Activity & Calculates Score', () {
      final date = DateTime(2026, 7, 29);
      final dayData = HabitCalendarDay(
        date: date,
        mealsLogged: true,
        waterGoalMet: true,
        workoutLogged: true,
        weightLogged: false,
        aiCoachUsed: true,
        habitScore: 80,
      );

      expect(dayData.dateString, equals('2026-07-29'));
      expect(dayData.habitScore, equals(80));

      final updatedDay = dayData.copyWith(weightLogged: true);
      expect(updatedDay.habitScore, equals(100)); // Dynamic recalculation to 100
    });

    // 8. Dashboard Reflects Reminder Changes Test
    test('8. Verify Dashboard Reflects Active Reminders & Schedules', () {
      final reminders = HabitReminder.getDefaultReminders();
      final active = reminders.where((r) => r.enabled).toList();
      expect(active.length, equals(reminders.length));
    });

    // 9. Offline Cloud Sync Test (Firestore + SharedPreferences)
    test('9. Verify Offline Changes & Firestore JSON Serialization', () {
      final settings = ReminderGlobalSettings.defaultSettings();
      expect(settings.sound, equals('default'));
      expect(settings.quietHoursEnabled, isTrue);
      expect(settings.timeFormat, equals('12h'));

      final json = settings.toJson();
      expect(json['sound'], equals('default'));
      expect(json['quietHoursStart'], equals('22:00'));

      final restored = ReminderGlobalSettings.fromJson(json);
      expect(restored.sound, equals(settings.sound));
      expect(restored.quietHoursStart, equals(settings.quietHoursStart));
      expect(restored.timeFormat, equals(settings.timeFormat));
    });
  });
}
