import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/exercise_log.dart';

class ExerciseRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _exerciseLogsCollection(String uid) =>
      _firestore.collection('users').doc(uid).collection('exercise_logs');

  String _formatDateKey(DateTime date) {
    final year = date.year;
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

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

  // Add exercise log with deterministic document ID & offline queue backup (Prevent duplicates)
  Future<void> addExerciseLog(String uid, ExerciseLog log) async {
    final docId = log.id.isNotEmpty ? log.id : _exerciseLogsCollection(uid).doc().id;
    final data = log.toFirestore();
    final dateStr = _formatDateKey(log.timestamp);

    final batch = _firestore.batch();
    batch.set(_exerciseLogsCollection(uid).doc(docId), data, SetOptions(merge: true));

    final dateDocRef = _firestore
        .collection('exercise_logs')
        .doc(uid)
        .collection(dateStr)
        .doc(docId);
    batch.set(dateDocRef, data, SetOptions(merge: true));

    try {
      await batch.commit();
    } catch (e) {
      debugPrint('Firestore write queued for offline sync: $e');
      await _queueOfflineLog(uid, docId, data);
    }
  }

  // Update existing exercise log document
  Future<void> updateExerciseLog(String uid, ExerciseLog log) async {
    if (log.id.isEmpty) return;
    final data = log.toFirestore();
    final dateStr = _formatDateKey(log.timestamp);

    final batch = _firestore.batch();
    batch.set(_exerciseLogsCollection(uid).doc(log.id), data, SetOptions(merge: true));
    batch.set(
      _firestore.collection('exercise_logs').doc(uid).collection(dateStr).doc(log.id),
      data,
      SetOptions(merge: true),
    );

    try {
      await batch.commit();
    } catch (e) {
      debugPrint('Firestore update queued for offline sync: $e');
      await _queueOfflineLog(uid, log.id, data);
    }
  }

  // Delete exercise log document
  Future<void> deleteExerciseLog(String uid, String logId, [DateTime? logDate]) async {
    final dateStr = _formatDateKey(logDate ?? DateTime.now());

    final batch = _firestore.batch();
    batch.delete(_exerciseLogsCollection(uid).doc(logId));
    batch.delete(
      _firestore.collection('exercise_logs').doc(uid).collection(dateStr).doc(logId),
    );

    try {
      await batch.commit();
    } catch (e) {
      debugPrint('Firestore delete error: $e');
    }
  }

  // Stream of exercise logs for a date range
  Stream<List<ExerciseLog>> getExerciseLogsForDateRange(String uid, DateTime startDate, DateTime endDate) {
    final start = DateTime(startDate.year, startDate.month, startDate.day);
    final end = DateTime(endDate.year, endDate.month, endDate.day, 23, 59, 59, 999);

    return _exerciseLogsCollection(uid)
        .where('timestamp', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('timestamp', isLessThanOrEqualTo: Timestamp.fromDate(end))
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => ExerciseLog.fromFirestore(doc)).toList());
  }

  // --- Offline Storage & Queue Management ---
  Future<void> _queueOfflineLog(String uid, String docId, Map<String, dynamic> data) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = 'offline_workout_queue_$uid';
      final currentQueue = prefs.getStringList(key) ?? [];

      final entry = jsonEncode({'id': docId, 'data': data});
      if (!currentQueue.contains(entry)) {
        currentQueue.add(entry);
        await prefs.setStringList(key, currentQueue);
      }
    } catch (e) {
      debugPrint('Error writing to local offline workout queue: $e');
    }
  }

  // Sync offline workouts to Firestore when connectivity is available
  Future<void> syncOfflineQueue(String uid) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = 'offline_workout_queue_$uid';
      final currentQueue = prefs.getStringList(key) ?? [];
      if (currentQueue.isEmpty) return;

      final batch = _firestore.batch();
      for (final raw in currentQueue) {
        final Map<String, dynamic> item = jsonDecode(raw);
        final String docId = item['id'];
        final Map<String, dynamic> data = item['data'];

        final dateStr = _formatDateKey(DateTime.now());

        batch.set(_exerciseLogsCollection(uid).doc(docId), data, SetOptions(merge: true));
        batch.set(
          _firestore.collection('exercise_logs').doc(uid).collection(dateStr).doc(docId),
          data,
          SetOptions(merge: true),
        );
      }

      await batch.commit();
      await prefs.remove(key);
      debugPrint('Successfully synced ${currentQueue.length} offline workouts to Firestore.');
    } catch (e) {
      debugPrint('Error syncing offline queue to Firestore: $e');
    }
  }
}
