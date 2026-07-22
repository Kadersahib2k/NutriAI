import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/exercise_log.dart';

class ExerciseRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _exerciseLogsCollection(String uid) =>
      _firestore.collection('users').doc(uid).collection('exercise_logs');

  // Stream of exercise logs for a specific day
  Stream<List<ExerciseLog>> getExerciseLogsForDay(String uid, DateTime date) {
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = DateTime(date.year, date.month, date.day, 23, 59, 59, 999);

    return _exerciseLogsCollection(uid)
        .where('timestamp', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
        .where('timestamp', isLessThanOrEqualTo: Timestamp.fromDate(endOfDay))
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => ExerciseLog.fromFirestore(doc)).toList());
  }

  // Add exercise log
  Future<void> addExerciseLog(String uid, ExerciseLog log) async {
    await _exerciseLogsCollection(uid).add(log.toFirestore());
  }

  // Delete exercise log
  Future<void> deleteExerciseLog(String uid, String logId) async {
    await _exerciseLogsCollection(uid).doc(logId).delete();
  }
}
