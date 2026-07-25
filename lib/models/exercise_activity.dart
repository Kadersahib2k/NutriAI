import 'package:flutter/material.dart';

class ExerciseActivity {
  final String id;
  final String name;
  final String category;
  final double metLight;
  final double metModerate;
  final double metVigorous;
  final IconData icon;
  final String description;

  const ExerciseActivity({
    required this.id,
    required this.name,
    required this.category,
    required this.metLight,
    required this.metModerate,
    required this.metVigorous,
    required this.icon,
    required this.description,
  });

  double getMetForIntensity(String intensity) {
    switch (intensity.toLowerCase()) {
      case 'light':
        return metLight;
      case 'vigorous':
      case 'high':
        return metVigorous;
      case 'moderate':
      default:
        return metModerate;
    }
  }
}

const List<ExerciseActivity> defaultExerciseActivities = [
  ExerciseActivity(
    id: 'walking',
    name: 'Walking',
    category: 'Cardio',
    metLight: 2.8,
    metModerate: 3.8,
    metVigorous: 5.0,
    icon: Icons.directions_walk,
    description: 'Casual or brisk outdoor/indoor walking',
  ),
  ExerciseActivity(
    id: 'running',
    name: 'Running',
    category: 'Cardio',
    metLight: 6.0,
    metModerate: 8.3,
    metVigorous: 11.5,
    icon: Icons.directions_run,
    description: 'Treadmill, track, or outdoor running',
  ),
  ExerciseActivity(
    id: 'cycling',
    name: 'Cycling',
    category: 'Cardio',
    metLight: 4.0,
    metModerate: 7.5,
    metVigorous: 10.0,
    icon: Icons.directions_bike,
    description: 'Road cycling or stationary spin bike',
  ),
  ExerciseActivity(
    id: 'swimming',
    name: 'Swimming',
    category: 'Cardio',
    metLight: 4.5,
    metModerate: 7.0,
    metVigorous: 10.0,
    icon: Icons.pool,
    description: 'Freestyle, breaststroke, or pool laps',
  ),
  ExerciseActivity(
    id: 'yoga',
    name: 'Yoga',
    category: 'Flexibility',
    metLight: 2.3,
    metModerate: 3.3,
    metVigorous: 4.0,
    icon: Icons.self_improvement,
    description: 'Hatha, Vinyasa, or restorative flow',
  ),
  ExerciseActivity(
    id: 'strength',
    name: 'Strength Training',
    category: 'Strength',
    metLight: 3.5,
    metModerate: 5.0,
    metVigorous: 6.0,
    icon: Icons.fitness_center,
    description: 'Free weights, dumbbells, & machine workouts',
  ),
  ExerciseActivity(
    id: 'cardio',
    name: 'Cardio Workout',
    category: 'Cardio',
    metLight: 4.5,
    metModerate: 6.5,
    metVigorous: 8.5,
    icon: Icons.favorite,
    description: 'Aerobics, elliptical, or dance workout',
  ),
  ExerciseActivity(
    id: 'hiit',
    name: 'HIIT',
    category: 'Cardio',
    metLight: 6.0,
    metModerate: 8.0,
    metVigorous: 11.0,
    icon: Icons.flash_on,
    description: 'High-intensity interval circuit training',
  ),
  ExerciseActivity(
    id: 'stretching',
    name: 'Stretching',
    category: 'Flexibility',
    metLight: 2.0,
    metModerate: 2.8,
    metVigorous: 3.5,
    icon: Icons.accessibility_new,
    description: 'Full-body stretching & mobility exercises',
  ),
  ExerciseActivity(
    id: 'jump_rope',
    name: 'Jump Rope',
    category: 'Cardio',
    metLight: 8.0,
    metModerate: 10.0,
    metVigorous: 12.3,
    icon: Icons.sports_gymnastics,
    description: 'Skipping rope cardio conditioning',
  ),
  ExerciseActivity(
    id: 'basketball',
    name: 'Basketball',
    category: 'Sports',
    metLight: 4.5,
    metModerate: 6.5,
    metVigorous: 8.0,
    icon: Icons.sports_basketball,
    description: 'Half-court or full-court game',
  ),
  ExerciseActivity(
    id: 'hiking',
    name: 'Hiking',
    category: 'Sports',
    metLight: 4.5,
    metModerate: 6.0,
    metVigorous: 8.5,
    icon: Icons.hiking,
    description: 'Outdoor trail or mountain hiking',
  ),
  ExerciseActivity(
    id: 'boxing',
    name: 'Boxing',
    category: 'Sports',
    metLight: 5.5,
    metModerate: 7.8,
    metVigorous: 10.5,
    icon: Icons.sports_mma,
    description: 'Heavy bag, shadow boxing, or sparring',
  ),
  ExerciseActivity(
    id: 'other',
    name: 'Other',
    category: 'Other',
    metLight: 3.0,
    metModerate: 5.0,
    metVigorous: 7.0,
    icon: Icons.more_horiz,
    description: 'Custom activity or unlisted exercise',
  ),
];
