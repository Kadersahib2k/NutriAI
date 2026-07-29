import 'package:cloud_firestore/cloud_firestore.dart';

class AIChatThread {
  final String id;
  final String title;
  final String category;
  final String userMessage;
  final String aiResponse;
  final DateTime timestamp;

  AIChatThread({
    required this.id,
    required this.title,
    required this.category,
    required this.userMessage,
    required this.aiResponse,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'category': category,
      'userMessage': userMessage,
      'aiResponse': aiResponse,
      'timestamp': Timestamp.fromDate(timestamp),
    };
  }

  factory AIChatThread.fromMap(Map<String, dynamic> map, String docId) {
    DateTime ts = DateTime.now();
    if (map['timestamp'] is Timestamp) {
      ts = (map['timestamp'] as Timestamp).toDate();
    } else if (map['timestamp'] is String) {
      ts = DateTime.tryParse(map['timestamp']) ?? DateTime.now();
    }

    return AIChatThread(
      id: map['id'] ?? docId,
      title: map['title'] ?? map['userMessage'] ?? 'AI Conversation',
      category: map['category'] ?? 'General Q&A',
      userMessage: map['userMessage'] ?? '',
      aiResponse: map['aiResponse'] ?? '',
      timestamp: ts,
    );
  }
}
