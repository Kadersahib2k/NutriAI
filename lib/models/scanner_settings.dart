import 'package:cloud_firestore/cloud_firestore.dart';

class ScannerSettings {
  final bool autoScanBarcode;
  final bool vibrateOnScan;
  final bool soundOnScan;
  final double aiConfidenceThreshold;
  final bool cameraFlashDefault;
  final DateTime updatedAt;

  ScannerSettings({
    this.autoScanBarcode = true,
    this.vibrateOnScan = true,
    this.soundOnScan = true,
    this.aiConfidenceThreshold = 0.85,
    this.cameraFlashDefault = false,
    DateTime? updatedAt,
  }) : updatedAt = updatedAt ?? DateTime.now();

  factory ScannerSettings.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return ScannerSettings(
      autoScanBarcode: data['autoScanBarcode'] as bool? ?? true,
      vibrateOnScan: data['vibrateOnScan'] as bool? ?? true,
      soundOnScan: data['soundOnScan'] as bool? ?? true,
      aiConfidenceThreshold: (data['aiConfidenceThreshold'] as num?)?.toDouble() ?? 0.85,
      cameraFlashDefault: data['cameraFlashDefault'] as bool? ?? false,
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'autoScanBarcode': autoScanBarcode,
      'vibrateOnScan': vibrateOnScan,
      'soundOnScan': soundOnScan,
      'aiConfidenceThreshold': aiConfidenceThreshold,
      'cameraFlashDefault': cameraFlashDefault,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  ScannerSettings copyWith({
    bool? autoScanBarcode,
    bool? vibrateOnScan,
    bool? soundOnScan,
    double? aiConfidenceThreshold,
    bool? cameraFlashDefault,
  }) {
    return ScannerSettings(
      autoScanBarcode: autoScanBarcode ?? this.autoScanBarcode,
      vibrateOnScan: vibrateOnScan ?? this.vibrateOnScan,
      soundOnScan: soundOnScan ?? this.soundOnScan,
      aiConfidenceThreshold: aiConfidenceThreshold ?? this.aiConfidenceThreshold,
      cameraFlashDefault: cameraFlashDefault ?? this.cameraFlashDefault,
      updatedAt: DateTime.now(),
    );
  }
}
