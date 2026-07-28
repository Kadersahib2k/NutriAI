import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/food_log.dart';
import '../models/scan_history_item.dart';

/// Offline Support Service handling local disk queueing, idempotent upload retries,
/// and duplicate meal entry prevention.
class OfflineSyncService {
  static const String _pendingFoodLogsKey = 'offline_pending_food_logs';
  static const String _pendingScanHistoryKey = 'offline_pending_scan_history';

  OfflineSyncService._();

  /// Enqueues a food log locally when device is offline.
  static Future<void> enqueueFoodLog(String uid, FoodLog log) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final List<String> currentQueue = prefs.getStringList('${_pendingFoodLogsKey}_$uid') ?? [];

      final logData = log.toFirestore();
      logData['id'] = log.id.isNotEmpty ? log.id : 'offline_${DateTime.now().millisecondsSinceEpoch}';
      
      final encoded = jsonEncode(logData);
      
      // Prevent duplicate insertion into local queue
      if (!currentQueue.contains(encoded)) {
        currentQueue.add(encoded);
        await prefs.setStringList('${_pendingFoodLogsKey}_$uid', currentQueue);
        debugPrint('[OfflineSyncService] Queued food log locally: ${log.name} (Queue size: ${currentQueue.length})');
      }
    } catch (e) {
      debugPrint('[OfflineSyncService] Error queueing food log: $e');
    }
  }

  /// Enqueues a scan history item locally when offline.
  static Future<void> enqueueScanHistory(String uid, ScanHistoryItem item) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final List<String> currentQueue = prefs.getStringList('${_pendingScanHistoryKey}_$uid') ?? [];

      final itemData = item.toFirestore();
      final encoded = jsonEncode(itemData);

      if (!currentQueue.contains(encoded)) {
        currentQueue.add(encoded);
        await prefs.setStringList('${_pendingScanHistoryKey}_$uid', currentQueue);
        debugPrint('[OfflineSyncService] Queued scan history item locally: ${item.foodItem.name}');
      }
    } catch (e) {
      debugPrint('[OfflineSyncService] Error queueing scan history item: $e');
    }
  }

  /// Returns total pending items queued offline.
  static Future<int> getPendingQueueCount(String uid) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final logs = prefs.getStringList('${_pendingFoodLogsKey}_$uid') ?? [];
      final history = prefs.getStringList('${_pendingScanHistoryKey}_$uid') ?? [];
      return logs.length + history.length;
    } catch (_) {
      return 0;
    }
  }

  /// Automatically retries and flushes offline pending queues to Firestore.
  /// Uses deterministic document IDs to prevent duplicate meal entries.
  static Future<void> processPendingQueue(String uid) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final foodLogsQueue = prefs.getStringList('${_pendingFoodLogsKey}_$uid') ?? [];
      final historyQueue = prefs.getStringList('${_pendingScanHistoryKey}_$uid') ?? [];

      if (foodLogsQueue.isEmpty && historyQueue.isEmpty) return;

      debugPrint('[OfflineSyncService] Syncing pending offline items (Logs: ${foodLogsQueue.length}, History: ${historyQueue.length})...');

      final List<String> remainingLogs = [];
      final List<String> remainingHistory = [];

      // 1. Process pending food logs
      for (final rawJson in foodLogsQueue) {
        try {
          final Map<String, dynamic> map = jsonDecode(rawJson) as Map<String, dynamic>;
          final docId = map['id']?.toString() ?? 'offline_${DateTime.now().millisecondsSinceEpoch}';

          // Convert ISO timestamps back to Timestamp for Firestore
          final timestamp = map['timestamp'] != null ? Timestamp.fromDate(DateTime.parse(map['timestamp'].toString())) : Timestamp.now();
          map['timestamp'] = timestamp;

          // Idempotent write using doc(docId).set() to prevent duplicate entries
          await FirebaseFirestore.instance
              .collection('users')
              .doc(uid)
              .collection('food_logs')
              .doc(docId)
              .set(map, SetOptions(merge: true));

          debugPrint('[OfflineSyncService] Successfully synced offline food log: ${map['name']}');
        } catch (e) {
          debugPrint('[OfflineSyncService] Retrying later for log item: $e');
          remainingLogs.add(rawJson);
        }
      }

      // 2. Process pending scan history
      for (final rawJson in historyQueue) {
        try {
          final Map<String, dynamic> map = jsonDecode(rawJson) as Map<String, dynamic>;
          final docId = map['id']?.toString() ?? 'history_${DateTime.now().millisecondsSinceEpoch}';
          
          if (map['timestamp'] != null) {
            map['timestamp'] = Timestamp.fromDate(DateTime.parse(map['timestamp'].toString()));
          }

          await FirebaseFirestore.instance
              .collection('users')
              .doc(uid)
              .collection('scan_history')
              .doc(docId)
              .set(map, SetOptions(merge: true));

          debugPrint('[OfflineSyncService] Successfully synced offline scan history');
        } catch (e) {
          remainingHistory.add(rawJson);
        }
      }

      // Update remaining queues
      await prefs.setStringList('${_pendingFoodLogsKey}_$uid', remainingLogs);
      await prefs.setStringList('${_pendingScanHistoryKey}_$uid', remainingHistory);

    } catch (e) {
      debugPrint('[OfflineSyncService] Error processing offline pending queue: $e');
    }
  }
}
