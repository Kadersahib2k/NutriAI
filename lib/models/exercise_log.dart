import 'package:cloud_firestore/cloud_firestore.dart';

class ExerciseLog {
  final String id;
  final String activityName;
  final int durationMinutes;
  final double caloriesBurned;
  final DateTime timestamp;

  ExerciseLog({
    required this.id,
    required this.activityName,
    required this.durationMinutes,
    required this.caloriesBurned,
    required this.timestamp,
  });

  factory ExerciseLog.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return ExerciseLog(
      id: doc.id,
      activityName: data['activityName'] ?? '',
      durationMinutes: data['durationMinutes'] as int? ?? 0,
      caloriesBurned: (data['caloriesBurned'] as num?)?.toDouble() ?? 0.0,
      timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'activityName': activityName,
      'durationMinutes': durationMinutes,
      'caloriesBurned': caloriesBurned,
      'timestamp': Timestamp.fromDate(timestamp),
    };
  }

  ExerciseLog copyWith({
    String? id,
    String? activityName,
    int? durationMinutes,
    double? caloriesBurned,
    DateTime? timestamp,
  }) {
    return ExerciseLog(
      id: id ?? this.id,
      activityName: activityName ?? this.activityName,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      caloriesBurned: caloriesBurned ?? this.caloriesBurned,
      timestamp: timestamp ?? this.timestamp,
    );
  }
}
