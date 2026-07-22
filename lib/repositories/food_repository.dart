import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/food_log.dart';

class FoodRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _foodLogsCollection(String uid) =>
      _firestore.collection('users').doc(uid).collection('food_logs');

  // Stream of food logs for a specific day (in user's local time)
  Stream<List<FoodLog>> getFoodLogsForDay(String uid, DateTime date) {
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = DateTime(date.year, date.month, date.day, 23, 59, 59, 999);

    return _foodLogsCollection(uid)
        .where('timestamp', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
        .where('timestamp', isLessThanOrEqualTo: Timestamp.fromDate(endOfDay))
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => FoodLog.fromFirestore(doc)).toList());
  }

  // Add food log
  Future<void> addFoodLog(String uid, FoodLog log) async {
    await _foodLogsCollection(uid).add(log.toFirestore());
  }

  // Delete food log
  Future<void> deleteFoodLog(String uid, String logId) async {
    await _foodLogsCollection(uid).doc(logId).delete();
  }
}
