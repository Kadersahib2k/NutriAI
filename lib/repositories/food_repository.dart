import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/food_log.dart';
import '../models/food_item.dart';
import '../models/favorite_item.dart';
import '../models/scan_history_item.dart';
import '../models/scanner_settings.dart';
import '../services/offline_sync_service.dart';

class FoodRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _foodLogsCollection(String uid) =>
      _firestore.collection('users').doc(uid).collection('food_logs');

  CollectionReference<Map<String, dynamic>> _customFoodsCollection(String uid) =>
      _firestore.collection('users').doc(uid).collection('custom_foods');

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

  // Add food log (Supports Offline Queueing & Duplicate Prevention)
  Future<void> addFoodLog(String uid, FoodLog log) async {
    final logId = log.id.isNotEmpty ? log.id : 'food_log_${DateTime.now().millisecondsSinceEpoch}';
    final targetLog = log.id.isNotEmpty ? log : log.copyWith(id: logId);

    try {
      // 1. Primary idempotent write to prevent duplicate entries
      await _foodLogsCollection(uid).doc(logId).set(targetLog.toFirestore(), SetOptions(merge: true));

      // 2. Secondary write mapping to meal_logs/{uid}/{yyyy-MM-dd}/{meal_type}/items
      final year = targetLog.timestamp.year;
      final month = targetLog.timestamp.month.toString().padLeft(2, '0');
      final day = targetLog.timestamp.day.toString().padLeft(2, '0');
      final dateStr = '$year-$month-$day';

      final mealTypeFolder = targetLog.mealType.toLowerCase() == 'snack' ? 'snacks' : targetLog.mealType.toLowerCase();

      await _firestore
          .collection('meal_logs')
          .doc(uid)
          .collection(dateStr)
          .doc(mealTypeFolder)
          .collection('items')
          .doc(logId)
          .set(targetLog.toFirestore(), SetOptions(merge: true));

      // 3. Update the daily summary in Firestore
      await _updateDailySummaryForDate(uid, targetLog.timestamp);
    } catch (e) {
      // If offline or network error, queue item locally to retry when online
      await OfflineSyncService.enqueueFoodLog(uid, targetLog);
    }
  }

  // Delete food log
  Future<void> deleteFoodLog(String uid, String logId) async {
    // Fetch the log metadata first to determine its date/timestamp
    final docSnapshot = await _foodLogsCollection(uid).doc(logId).get();
    if (!docSnapshot.exists) return;

    final data = docSnapshot.data();
    DateTime? logDate;
    if (data != null) {
      final timestampObj = data['timestamp'];
      if (timestampObj is Timestamp) {
        logDate = timestampObj.toDate();
      }
    }

    // Delete primary log
    await _foodLogsCollection(uid).doc(logId).delete();

    // Recalculate summary if date was found
    if (logDate != null) {
      await _updateDailySummaryForDate(uid, logDate);
    }
  }

  // Helper method to sync daily summary whenever meals change
  Future<void> _updateDailySummaryForDate(String uid, DateTime date) async {
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = DateTime(date.year, date.month, date.day, 23, 59, 59, 999);

    // 1. Fetch all logs for this day
    final snapshot = await _foodLogsCollection(uid)
        .where('timestamp', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
        .where('timestamp', isLessThanOrEqualTo: Timestamp.fromDate(endOfDay))
        .get();

    final logs = snapshot.docs.map((doc) => FoodLog.fromFirestore(doc)).toList();

    // 2. Compute summary totals
    double caloriesConsumed = 0.0;
    double protein = 0.0;
    double carbs = 0.0;
    double fat = 0.0;
    double fiber = 0.0;
    int breakfastCount = 0;
    int lunchCount = 0;
    int dinnerCount = 0;
    int snackCount = 0;

    for (final log in logs) {
      caloriesConsumed += log.calories;
      protein += log.protein;
      carbs += log.carbs;
      fat += log.fat;
      fiber += log.fiber;

      final mType = log.mealType.toLowerCase();
      if (mType == 'breakfast') {
        breakfastCount++;
      } else if (mType == 'lunch') {
        lunchCount++;
      } else if (mType == 'dinner') {
        dinnerCount++;
      } else if (mType == 'snack' || mType == 'snacks') {
        snackCount++;
      }
    }

    final year = date.year;
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    final dateStr = '$year-$month-$day';

    // 3. Write summary using merge options to preserve other fields (e.g. water, workout)
    await _firestore
        .collection('daily_summary')
        .doc(uid)
        .collection('days')
        .doc(dateStr)
        .set({
      'caloriesConsumed': caloriesConsumed,
      'protein': protein,
      'carbs': carbs,
      'fat': fat,
      'fiber': fiber,
      'breakfastCount': breakfastCount,
      'lunchCount': lunchCount,
      'dinnerCount': dinnerCount,
      'snackCount': snackCount,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  // Add custom food to search library
  Future<void> addCustomFood(String uid, FoodItem item) async {
    await _customFoodsCollection(uid).add(item.toFirestore());
  }

  // Get custom foods list
  Future<List<FoodItem>> getCustomFoods(String uid) async {
    final snapshot = await _customFoodsCollection(uid).get();
    return snapshot.docs.map((doc) => FoodItem.fromFirestore(doc)).toList();
  }

  // --- TASK 13 FIRESTORE STRUCTURE COLLECTIONS ---
  // 1. favorite_foods/{uid}/items
  CollectionReference<Map<String, dynamic>> _favoriteFoodsCollection(String uid) =>
      _firestore.collection('favorite_foods').doc(uid).collection('items');
  CollectionReference<Map<String, dynamic>> _favoriteFoodsUserSubcollection(String uid) =>
      _firestore.collection('users').doc(uid).collection('favorite_foods');

  // Toggle favorite food (writes to both favorite_foods/{uid}/items and users/{uid}/favorite_foods)
  Future<void> toggleFavoriteFood(String uid, FoodItem item, bool isFavorite) async {
    final docRefPrimary = _favoriteFoodsCollection(uid).doc(item.id);
    final docRefUser = _favoriteFoodsUserSubcollection(uid).doc(item.id);

    if (isFavorite) {
      final favoriteItem = FavoriteItem(id: item.id, foodItem: item, categoryTag: item.category);
      final data = favoriteItem.toFirestore();
      await docRefPrimary.set(data, SetOptions(merge: true));
      await docRefUser.set(data, SetOptions(merge: true));
    } else {
      await docRefPrimary.delete();
      await docRefUser.delete();
    }
  }

  // Pin / Unpin Favorite item
  Future<void> togglePinFavorite(String uid, String foodId, bool isPinned) async {
    final updateData = {
      'isPinned': isPinned,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    await _favoriteFoodsCollection(uid).doc(foodId).set(updateData, SetOptions(merge: true));
    await _favoriteFoodsUserSubcollection(uid).doc(foodId).set(updateData, SetOptions(merge: true));
  }

  // Update Favorite category organization
  Future<void> updateFavoriteCategory(String uid, String foodId, String categoryTag) async {
    final updateData = {
      'categoryTag': categoryTag,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    await _favoriteFoodsCollection(uid).doc(foodId).set(updateData, SetOptions(merge: true));
    await _favoriteFoodsUserSubcollection(uid).doc(foodId).set(updateData, SetOptions(merge: true));
  }

  // Remove Favorite item
  Future<void> removeFavoriteFood(String uid, String foodId) async {
    await _favoriteFoodsCollection(uid).doc(foodId).delete();
    await _favoriteFoodsUserSubcollection(uid).doc(foodId).delete();
  }

  // Get favorites stream
  Stream<List<FoodItem>> getFavoriteFoods(String uid) {
    return _favoriteFoodsCollection(uid)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => FoodItem.fromFirestore(doc)).toList());
  }

  // Get structured FavoriteItems stream (supports pinning & organizing)
  Stream<List<FavoriteItem>> getFavoriteItemsStream(String uid) {
    return _favoriteFoodsCollection(uid)
        .snapshots()
        .map((snapshot) {
          final items = snapshot.docs.map((doc) => FavoriteItem.fromFirestore(doc)).toList();
          items.sort((a, b) {
            if (a.isPinned && !b.isPinned) return -1;
            if (!a.isPinned && b.isPinned) return 1;
            return b.addedAt.compareTo(a.addedAt);
          });
          return items;
        });
  }

  // --- SCAN HISTORY (Task 13: scan_history/{uid}/scans) ---
  CollectionReference<Map<String, dynamic>> _scanHistoryCollection(String uid) =>
      _firestore.collection('scan_history').doc(uid).collection('scans');
  CollectionReference<Map<String, dynamic>> _scanHistoryUserSubcollection(String uid) =>
      _firestore.collection('users').doc(uid).collection('scan_history');

  // Add scan history entry (Supports Offline Queueing & Duplicate Prevention)
  Future<void> addScanHistory(String uid, ScanHistoryItem item) async {
    final docId = item.id.isNotEmpty ? item.id : 'history_${DateTime.now().millisecondsSinceEpoch}';
    final targetItem = item.id.isNotEmpty ? item : ScanHistoryItem(
      id: docId,
      scanType: item.scanType,
      barcodeValue: item.barcodeValue,
      foodItem: item.foodItem,
      timestamp: item.timestamp,
      confidence: item.confidence,
    );

    try {
      await _scanHistoryCollection(uid).doc(docId).set(targetItem.toFirestore(), SetOptions(merge: true));
      await _scanHistoryUserSubcollection(uid).doc(docId).set(targetItem.toFirestore(), SetOptions(merge: true));
    } catch (e) {
      await OfflineSyncService.enqueueScanHistory(uid, targetItem);
    }
  }

  // Delete single scan history entry
  Future<void> deleteScanHistoryItem(String uid, String historyId) async {
    await _scanHistoryCollection(uid).doc(historyId).delete();
    await _scanHistoryUserSubcollection(uid).doc(historyId).delete();
  }

  // Clear all scan history for user
  Future<void> clearAllScanHistory(String uid) async {
    final snapshot = await _scanHistoryCollection(uid).get();
    final batch = _firestore.batch();
    for (final doc in snapshot.docs) {
      batch.delete(doc.reference);
      batch.delete(_scanHistoryUserSubcollection(uid).doc(doc.id));
    }
    await batch.commit();
  }

  // Task 16 Performance Optimization: Lazy loading scan history stream with limit query to minimize Firestore read counts
  Stream<List<ScanHistoryItem>> getScanHistoryStream(String uid, {int limit = 15}) {
    return _scanHistoryCollection(uid)
        .orderBy('timestamp', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => ScanHistoryItem.fromFirestore(doc)).toList());
  }

  // --- SCANNER SETTINGS (Task 13: scanner_settings/{uid}) ---
  DocumentReference<Map<String, dynamic>> _scannerSettingsDoc(String uid) =>
      _firestore.collection('scanner_settings').doc(uid);

  // Stream scanner settings
  Stream<ScannerSettings> getScannerSettingsStream(String uid) {
    return _scannerSettingsDoc(uid).snapshots().map((snapshot) {
      if (snapshot.exists) {
        return ScannerSettings.fromFirestore(snapshot);
      }
      return ScannerSettings(); // Default settings
    });
  }

  // Update scanner settings
  Future<void> updateScannerSettings(String uid, ScannerSettings settings) async {
    await _scannerSettingsDoc(uid).set(settings.toFirestore(), SetOptions(merge: true));
  }
}

