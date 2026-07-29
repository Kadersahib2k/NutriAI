import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/ai/ai_nutrition_analysis_engine.dart';

class AINutritionReportRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference _getReportCollection(String userId) {
    return _firestore.collection('nutrition_reports').doc(userId).collection('reports');
  }

  /// Save daily nutrition report to Firestore at nutrition_reports/{uid}/{report_id}
  Future<void> saveNutritionReport(String userId, NutritionHealthReport report) async {
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    await _getReportCollection(userId).doc(id).set({
      'id': id,
      'timestamp': FieldValue.serverTimestamp(),
      'healthScore': report.healthScore,
      'summaryTitle': report.summaryTitle,
      'summaryNarrative': report.summaryNarrative,
      'totalCalories': report.totalCalories,
      'totalProtein': report.totalProtein,
      'totalCarbs': report.totalCarbs,
      'totalFat': report.totalFat,
      'totalFiber': report.totalFiber,
      'totalSugar': report.totalSugar,
      'totalWater': report.totalWater,
      'findings': report.findings.map((f) => {
        'id': f.id,
        'title': f.title,
        'description': f.description,
        'recommendation': f.recommendation,
        'severity': f.severity.name,
      }).toList(),
    });
  }
}
