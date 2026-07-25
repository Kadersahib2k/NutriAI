import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/water_log.dart';

class WaterRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _waterLogsCollection(String uid, String dateKey) =>
      _firestore.collection('water_logs').doc(uid).collection(dateKey);

  String _formatDateKey(DateTime date) {
    final year = date.year;
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  // Stream of water logs for a specific day using path: water_logs/{uid}/{yyyy-MM-dd}
  Stream<List<WaterLog>> getWaterLogsForDay(String uid, DateTime date) {
    final dateKey = _formatDateKey(date);
    return _waterLogsCollection(uid, dateKey)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => WaterLog.fromFirestore(doc)).toList());
  }

  // Add water log to subcollection of specific day
  Future<void> addWaterLog(String uid, WaterLog log) async {
    final dateKey = _formatDateKey(log.timestamp);
    await _waterLogsCollection(uid, dateKey).add(log.toFirestore());
  }

  // Delete water log using path: water_logs/{uid}/{yyyy-MM-dd}/{logId}
  Future<void> deleteWaterLog(String uid, String logId, DateTime date) async {
    final dateKey = _formatDateKey(date);
    await _waterLogsCollection(uid, dateKey).doc(logId).delete();
  }

  // Update water log using path: water_logs/{uid}/{yyyy-MM-dd}/{logId}
  Future<void> updateWaterLog(String uid, String logId, DateTime date, int newAmount) async {
    final dateKey = _formatDateKey(date);
    await _waterLogsCollection(uid, dateKey).doc(logId).update({'amountMl': newAmount});
  }
}
