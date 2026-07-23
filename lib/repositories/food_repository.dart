import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/food_log.dart';
import '../models/food_item.dart';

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

  // Add food log
  Future<void> addFoodLog(String uid, FoodLog log) async {
    // 1. Primary write for backward compatibility with home dashboard
    await _foodLogsCollection(uid).add(log.toFirestore());

    // 2. Secondary write mapping to meal_logs/{uid}/{yyyy-MM-dd}/{meal_type}/items
    final year = log.timestamp.year;
    final month = log.timestamp.month.toString().padLeft(2, '0');
    final day = log.timestamp.day.toString().padLeft(2, '0');
    final dateStr = '$year-$month-$day';

    final mealTypeFolder = log.mealType.toLowerCase() == 'snack' ? 'snacks' : log.mealType.toLowerCase();

    await _firestore
        .collection('meal_logs')
        .doc(uid)
        .collection(dateStr)
        .doc(mealTypeFolder)
        .collection('items')
        .add(log.toFirestore());

    // 3. Update the daily summary in Firestore
    await _updateDailySummaryForDate(uid, log.timestamp);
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

  CollectionReference<Map<String, dynamic>> _favoriteFoodsCollection(String uid) =>
      _firestore.collection('users').doc(uid).collection('favorite_foods');

  // Toggle favorite food
  Future<void> toggleFavoriteFood(String uid, FoodItem item, bool isFavorite) async {
    final docRef = _favoriteFoodsCollection(uid).doc(item.id);
    if (isFavorite) {
      await docRef.set(item.toFirestore());
    } else {
      await docRef.delete();
    }
  }

  // Get favorites stream
  Stream<List<FoodItem>> getFavoriteFoods(String uid) {
    return _favoriteFoodsCollection(uid)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => FoodItem.fromFirestore(doc)).toList());
  }
}

