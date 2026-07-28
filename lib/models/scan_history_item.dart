import 'package:cloud_firestore/cloud_firestore.dart';
import 'food_item.dart';

class ScanHistoryItem {
  final String id;
  final String scanType; // 'barcode', 'camera_ai', 'search'
  final String? barcodeValue;
  final FoodItem foodItem;
  final DateTime timestamp;
  final double confidence;

  ScanHistoryItem({
    required this.id,
    required this.scanType,
    this.barcodeValue,
    required this.foodItem,
    required this.timestamp,
    this.confidence = 0.94,
  });

  factory ScanHistoryItem.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    final foodData = data['foodItem'] as Map<String, dynamic>? ?? {};

    return ScanHistoryItem(
      id: doc.id,
      scanType: data['scanType'] as String? ?? 'barcode',
      barcodeValue: data['barcodeValue'] as String?,
      foodItem: FoodItem.fromMap(foodData, doc.id),
      timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      confidence: (data['confidence'] as num?)?.toDouble() ?? 0.94,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'id': id,
      'scanType': scanType,
      'barcodeValue': barcodeValue,
      'foodItem': foodItem.toMap(),
      'timestamp': Timestamp.fromDate(timestamp),
      'confidence': confidence,
    };
  }
}
