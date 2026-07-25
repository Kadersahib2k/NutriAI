import 'package:cloud_firestore/cloud_firestore.dart';

class ExerciseLog {
  final String id;
  final String activityName;
  final int durationMinutes;
  final double caloriesBurned;
  final DateTime timestamp;
  final String category;
  final String intensity;
  final double met;
  final DateTime? startTime;
  final DateTime? endTime;
  final String? notes;

  ExerciseLog({
    required this.id,
    required this.activityName,
    required this.durationMinutes,
    required this.caloriesBurned,
    required this.timestamp,
    this.category = 'Cardio',
    this.intensity = 'Moderate',
    this.met = 4.0,
    this.startTime,
    this.endTime,
    this.notes,
  });

  String get exerciseName => activityName;
  int get duration => durationMinutes;
  DateTime get date => timestamp;

  DateTime get calculatedStartTime => startTime ?? timestamp;
  DateTime get calculatedEndTime => endTime ?? calculatedStartTime.add(Duration(minutes: durationMinutes));

  factory ExerciseLog.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    final timestampVal = (data['timestamp'] as Timestamp?)?.toDate() ??
        (data['date'] as Timestamp?)?.toDate() ??
        DateTime.now();
    final durationVal = data['durationMinutes'] as int? ?? data['duration'] as int? ?? 0;

    final startVal = (data['startTime'] as Timestamp?)?.toDate() ?? timestampVal;
    final endVal = (data['endTime'] as Timestamp?)?.toDate() ?? startVal.add(Duration(minutes: durationVal));

    return ExerciseLog(
      id: doc.id,
      activityName: data['activityName'] as String? ?? data['exerciseName'] as String? ?? '',
      durationMinutes: durationVal,
      caloriesBurned: (data['caloriesBurned'] as num?)?.toDouble() ?? 0.0,
      timestamp: timestampVal,
      category: data['category'] as String? ?? 'Cardio',
      intensity: data['intensity'] as String? ?? 'Moderate',
      met: (data['met'] as num?)?.toDouble() ?? 4.0,
      startTime: startVal,
      endTime: endVal,
      notes: data['notes'] as String?,
    );
  }

  Map<String, dynamic> toFirestore() {
    final start = calculatedStartTime;
    final end = calculatedEndTime;
    return {
      'activityName': activityName,
      'exerciseName': activityName,
      'category': category,
      'durationMinutes': durationMinutes,
      'duration': durationMinutes,
      'caloriesBurned': caloriesBurned,
      'intensity': intensity,
      'startTime': Timestamp.fromDate(start),
      'endTime': Timestamp.fromDate(end),
      'timestamp': Timestamp.fromDate(timestamp),
      'date': Timestamp.fromDate(timestamp),
      'met': met,
      'notes': notes,
    };
  }

  ExerciseLog copyWith({
    String? id,
    String? activityName,
    int? durationMinutes,
    double? caloriesBurned,
    DateTime? timestamp,
    String? category,
    String? intensity,
    double? met,
    DateTime? startTime,
    DateTime? endTime,
    String? notes,
  }) {
    return ExerciseLog(
      id: id ?? this.id,
      activityName: activityName ?? this.activityName,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      caloriesBurned: caloriesBurned ?? this.caloriesBurned,
      timestamp: timestamp ?? this.timestamp,
      category: category ?? this.category,
      intensity: intensity ?? this.intensity,
      met: met ?? this.met,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      notes: notes ?? this.notes,
    );
  }
}
