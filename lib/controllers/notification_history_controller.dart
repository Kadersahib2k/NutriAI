import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/notification_history_item.dart';

class NotificationHistoryController extends ChangeNotifier {
  List<NotificationHistoryItem> _items = NotificationHistoryItem.getDefaultHistory();
  bool _isLoading = true;

  List<NotificationHistoryItem> get items => List.unmodifiable(_items);
  bool get isLoading => _isLoading;
  int get unreadCount => _items.where((i) => !i.opened).length;

  Future<void> init() async {
    _isLoading = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = prefs.getString('nutri_ai_notification_history_list');
      if (jsonString != null && jsonString.isNotEmpty) {
        final List<dynamic> jsonList = jsonDecode(jsonString);
        _items = jsonList.map((e) => NotificationHistoryItem.fromJson(e as Map<String, dynamic>)).toList();
      } else {
        _items = NotificationHistoryItem.getDefaultHistory();
      }
    } catch (e) {
      debugPrint('NotificationHistoryController: Error loading notification history - $e');
      _items = NotificationHistoryItem.getDefaultHistory();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _saveToStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonList = _items.map((e) => e.toJson()).toList();
      await prefs.setString('nutri_ai_notification_history_list', jsonEncode(jsonList));
    } catch (e) {
      debugPrint('NotificationHistoryController: Error saving notification history - $e');
    }
  }

  Future<void> addNotificationLog({
    required String title,
    required String message,
    required String category,
    String? targetRoute,
  }) async {
    final newItem = NotificationHistoryItem(
      id: 'hist_${DateTime.now().millisecondsSinceEpoch}',
      title: title,
      message: message,
      timeSent: DateTime.now(),
      opened: false,
      category: category,
      targetRoute: targetRoute ?? '/reminders',
    );

    _items.insert(0, newItem);
    notifyListeners();
    await _saveToStorage();
  }

  Future<void> markAsOpened(String id) async {
    final index = _items.indexWhere((i) => i.id == id);
    if (index != -1 && !_items[index].opened) {
      _items[index] = _items[index].copyWith(opened: true);
      notifyListeners();
      await _saveToStorage();
    }
  }

  Future<void> markAllAsOpened() async {
    _items = _items.map((i) => i.copyWith(opened: true)).toList();
    notifyListeners();
    await _saveToStorage();
  }

  Future<void> deleteHistoryItem(String id) async {
    _items.removeWhere((i) => i.id == id);
    notifyListeners();
    await _saveToStorage();
  }

  Future<void> clearAllHistory() async {
    _items.clear();
    notifyListeners();
    await _saveToStorage();
  }
}

final NotificationHistoryController notificationHistoryController = NotificationHistoryController();
