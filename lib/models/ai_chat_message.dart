import 'package:cloud_firestore/cloud_firestore.dart';

class AIChatMessage {
  final String id;
  final String sender; // 'user' or 'ai'
  final String text;
  final DateTime timestamp;
  final bool isError;

  AIChatMessage({
    required this.id,
    required this.sender,
    required this.text,
    required this.timestamp,
    this.isError = false,
  });

  bool get isUser => sender == 'user';
  bool get isAI => sender == 'ai';

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'sender': sender,
      'text': text,
      'timestamp': Timestamp.fromDate(timestamp),
      'isError': isError,
    };
  }

  factory AIChatMessage.fromMap(Map<String, dynamic> map, String docId) {
    DateTime ts = DateTime.now();
    if (map['timestamp'] is Timestamp) {
      ts = (map['timestamp'] as Timestamp).toDate();
    } else if (map['timestamp'] is String) {
      ts = DateTime.tryParse(map['timestamp']) ?? DateTime.now();
    }

    return AIChatMessage(
      id: map['id'] ?? docId,
      sender: map['sender'] ?? 'ai',
      text: map['text'] ?? '',
      timestamp: ts,
      isError: map['isError'] ?? false,
    );
  }
}
