import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/meal_template.dart';
import '../utils/meal_template_presets.dart';

class MealTemplateRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Task 13 path: meal_templates/{uid}/templates/{template_id}
  CollectionReference<Map<String, dynamic>> _mealTemplatesCollection(String uid) =>
      _firestore.collection('meal_templates').doc(uid).collection('templates');

  CollectionReference<Map<String, dynamic>> _userMealTemplatesSubcollection(String uid) =>
      _firestore.collection('users').doc(uid).collection('meal_templates');

  // Stream meal templates for a user (includes presets if collection empty)
  Stream<List<MealTemplate>> getMealTemplatesStream(String uid) {
    return _mealTemplatesCollection(uid).snapshots().map((snapshot) {
      if (snapshot.docs.isEmpty) {
        return MealTemplatePresets.defaultTemplates;
      }
      return snapshot.docs.map((doc) => MealTemplate.fromFirestore(doc)).toList();
    });
  }

  // Save custom meal template
  Future<void> saveMealTemplate(String uid, MealTemplate template) async {
    final docId = template.id.isNotEmpty ? template.id : 'template_${DateTime.now().millisecondsSinceEpoch}';
    final targetTemplate = template.copyWith(id: docId);

    final data = targetTemplate.toFirestore();
    await _mealTemplatesCollection(uid).doc(docId).set(data, SetOptions(merge: true));
    await _userMealTemplatesSubcollection(uid).doc(docId).set(data, SetOptions(merge: true));
  }

  // Delete custom meal template
  Future<void> deleteMealTemplate(String uid, String templateId) async {
    await _mealTemplatesCollection(uid).doc(templateId).delete();
    await _userMealTemplatesSubcollection(uid).doc(templateId).delete();
  }
}
