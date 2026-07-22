import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/water_log.dart';

class WaterRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _waterLogsCollection(String uid) =>
      _firestore.collection('users').doc(uid).collection('water_logs');

  // Stream of water logs for a specific day
  Stream<List<WaterLog>> getWaterLogsForDay(String uid, DateTime date) {
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = DateTime(date.year, date.month, date.day, 23, 59, 59, 999);

    return _waterLogsCollection(uid)
        .where('timestamp', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
        .where('timestamp', isLessThanOrEqualTo: Timestamp.fromDate(endOfDay))
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => WaterLog.fromFirestore(doc)).toList());
  }

  // Add water log
  Future<void> addWaterLog(String uid, WaterLog log) async {
    await _waterLogsCollection(uid).add(log.toFirestore());
  }

  // Delete water log
  Future<void> deleteWaterLog(String uid, String logId) async {
    await _waterLogsCollection(uid).doc(logId).delete();
  }
}
