import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/ai/ai_smart_recommendation_engine.dart';

class AIRecommendationsRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference _getRecommendationsCollection(String userId) {
    return _firestore.collection('recommendations').doc(userId).collection('items');
  }

  /// Save smart recommendation to Firestore at recommendations/{uid}/{rec_id}
  Future<void> saveRecommendation(String userId, SmartRecommendationItem item) async {
    await _getRecommendationsCollection(userId).doc(item.id).set({
      'id': item.id,
      'timestamp': FieldValue.serverTimestamp(),
      'title': item.title,
      'category': item.category,
      'description': item.description,
      'actionLabel': item.actionLabel,
      'actionType': item.actionType.name,
      'payload': item.payload,
    });
  }

  /// Stream of active recommendations for user
  Stream<List<Map<String, dynamic>>> getRecommendationsStream(String userId) {
    return _getRecommendationsCollection(userId).snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => doc.data() as Map<String, dynamic>).toList();
    });
  }
}
