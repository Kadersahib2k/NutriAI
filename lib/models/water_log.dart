import 'package:cloud_firestore/cloud_firestore.dart';

class WaterLog {
  final String id;
  final int amountMl;
  final DateTime timestamp;

  WaterLog({
    required this.id,
    required this.amountMl,
    required this.timestamp,
  });

  factory WaterLog.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return WaterLog(
      id: doc.id,
      amountMl: data['amountMl'] as int? ?? 0,
      timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'amountMl': amountMl,
      'timestamp': Timestamp.fromDate(timestamp),
    };
  }

  WaterLog copyWith({
    String? id,
    int? amountMl,
    DateTime? timestamp,
  }) {
    return WaterLog(
      id: id ?? this.id,
      amountMl: amountMl ?? this.amountMl,
      timestamp: timestamp ?? this.timestamp,
    );
  }
}
