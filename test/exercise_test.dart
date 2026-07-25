import 'package:flutter_test/flutter_test.dart';
import 'package:nutri_ai/models/exercise_log.dart';
import 'package:nutri_ai/models/exercise_activity.dart';
import 'package:nutri_ai/utils/exercise_calculator.dart';

void main() {
  group('Sprint 6 - Day 6: Exercise Tracking Testing Checklist', () {
    // 1. Calories burned are calculated correctly
    test('1. MET Calorie Burn Calculation Verification', () {
      // Walking: Moderate MET = 3.8, Weight = 70 kg, Duration = 30 mins
      final walkingCals = ExerciseCalculator.calculateCaloriesBurned(
        met: 3.8,
        weightKg: 70.0,
        durationMinutes: 30,
      );
      expect(walkingCals, closeTo(133.0, 0.1));

      // Running: Vigorous MET = 11.5, Weight = 70 kg, Duration = 30 mins
      final runningCals = ExerciseCalculator.calculateCaloriesBurned(
        met: 11.5,
        weightKg: 70.0,
        durationMinutes: 30,
      );
      expect(runningCals, closeTo(402.5, 0.1));
    });

    // 2. Workout logging & model serialization works
    test('2. Workout Logging & Serialization Verification', () {
      final now = DateTime.now();
      final log = ExerciseLog(
        id: 'test_doc_123',
        activityName: 'Running',
        durationMinutes: 30,
        caloriesBurned: 402.5,
        timestamp: now,
        category: 'Cardio',
        intensity: 'Vigorous',
        met: 11.5,
        notes: 'Test morning run',
      );

      final map = log.toFirestore();
      expect(map['activityName'], 'Running');
      expect(map['exerciseName'], 'Running');
      expect(map['durationMinutes'], 30);
      expect(map['caloriesBurned'], 402.5);
      expect(map['category'], 'Cardio');
      expect(map['intensity'], 'Vigorous');
      expect(map['notes'], 'Test morning run');
    });

    // 3. Statistics are calculated correctly
    test('3. Workout Statistics Aggregation', () {
      final now = DateTime.now();
      final logs = [
        ExerciseLog(
          id: 'log1',
          activityName: 'Brisk Walk',
          durationMinutes: 30,
          caloriesBurned: 133.0,
          timestamp: now,
          category: 'Cardio',
        ),
        ExerciseLog(
          id: 'log2',
          activityName: 'Weight Training',
          durationMinutes: 45,
          caloriesBurned: 225.0,
          timestamp: now,
          category: 'Strength',
        ),
      ];

      final stats = ExerciseCalculator.aggregateWorkoutStats(logs);
      expect(stats['totalMinutes'], 75);
      expect(stats['totalCalories'], 358.0);
      expect(stats['workoutCount'], 2);
      expect(stats['avgBurnRate'], 4.8); // 358 / 75 = 4.77 -> 4.8
    });

    // 4. Default Exercise Activities Catalog Check
    test('4. All 10 Required Exercise Categories Present in Catalog', () {
      final categories = defaultExerciseActivities.map((a) => a.id).toList();

      expect(categories.contains('walking'), isTrue);
      expect(categories.contains('running'), isTrue);
      expect(categories.contains('cycling'), isTrue);
      expect(categories.contains('swimming'), isTrue);
      expect(categories.contains('yoga'), isTrue);
      expect(categories.contains('strength'), isTrue);
      expect(categories.contains('cardio'), isTrue);
      expect(categories.contains('hiit'), isTrue);
      expect(categories.contains('stretching'), isTrue);
      expect(categories.contains('other'), isTrue);
    });

    // 5. Reusable calculation helpers test
    test('5. Reusable Calorie Calculation Helpers', () {
      final runningActivity = defaultExerciseActivities.firstWhere((a) => a.id == 'running');
      final cals = ExerciseCalculator.calculateCaloriesForActivity(
        activity: runningActivity,
        intensity: 'Vigorous',
        durationMinutes: 30,
        weightKg: 70.0,
      );
      expect(cals, closeTo(402.5, 0.1));
    });
  });
}
