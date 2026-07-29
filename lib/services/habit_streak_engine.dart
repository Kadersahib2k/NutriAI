import 'package:flutter/foundation.dart';
import '../models/habit_streak_model.dart';

class HabitStreakEngine {
  static final HabitStreakEngine instance = HabitStreakEngine._internal();
  HabitStreakEngine._internal();

  /// Evaluates a list of streaks against current date, resetting streaks if conditions weren't met
  List<StreakItem> evaluateAndResetStreaks(List<StreakItem> streaks) {
    final today = DateTime.now();
    final String todayStr = today.toIso8601String().split('T').first;
    final DateTime todayDateOnly = DateTime.parse(todayStr);

    return streaks.map((streak) {
      if (streak.lastActivityDate == null) {
        return streak.copyWith(currentStreak: 0, isCompletedToday: false);
      }

      try {
        final DateTime lastDate = DateTime.parse(streak.lastActivityDate!);
        final int differenceInDays = todayDateOnly.difference(lastDate).inDays;

        if (differenceInDays == 0) {
          // Logged today -> maintain current streak & completed status
          return streak.copyWith(isCompletedToday: true);
        } else if (differenceInDays == 1) {
          // Logged yesterday -> streak is active, pending today's log
          return streak.copyWith(isCompletedToday: false);
        } else {
          // Missed 2+ days -> Automatically reset current streak to 0!
          debugPrint('HabitStreakEngine: Resetting streak [${streak.title}] due to inactivity ($differenceInDays days missed).');
          return streak.copyWith(
            currentStreak: 0,
            isCompletedToday: false,
          );
        }
      } catch (e) {
        debugPrint('HabitStreakEngine: Error parsing date - $e');
        return streak;
      }
    }).toList();
  }

  /// Records activity today for a specific streak category and updates longest streak
  StreakItem recordActivity(StreakItem streak) {
    final todayStr = DateTime.now().toIso8601String().split('T').first;

    if (streak.lastActivityDate == todayStr && streak.isCompletedToday) {
      // Already recorded today
      return streak;
    }

    final int newCurrentStreak = streak.currentStreak + 1;
    final int newLongestStreak = newCurrentStreak > streak.longestStreak ? newCurrentStreak : streak.longestStreak;

    return streak.copyWith(
      currentStreak: newCurrentStreak,
      longestStreak: newLongestStreak,
      lastActivityDate: todayStr,
      isCompletedToday: true,
    );
  }
}
