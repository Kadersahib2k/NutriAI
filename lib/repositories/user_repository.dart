import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:nutri_ai/utils/health_calculator.dart';

class UserRepository {
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  // Collection reference helper
  CollectionReference<Map<String, dynamic>> get _usersCollection =>
      _firestore.collection('users');

  // Check if profile is completed
  Future<bool> isProfileCompleted(String uid) async {
    try {
      final doc = await _usersCollection.doc(uid).get();
      if (doc.exists) {
        final data = doc.data();
        return data?['isProfileCompleted'] == true;
      }
      return false;
    } catch (e) {
      // In case of error (e.g. offline, permission error), default to false
      return false;
    }
  }

  // Create or update user profile
  Future<void> saveUserProfile(String uid, String email, Map<String, dynamic> profileData) async {
    final double weight = (profileData['weight'] as num).toDouble();
    final double height = (profileData['height'] as num).toDouble();
    final int age = profileData['age'] as int;
    final String gender = profileData['gender'] as String;
    final String goal = profileData['goal'] as String;
    final String activityLevel = profileData['activityLevel'] as String;

    final targetCalories = HealthCalculator.calculateTargetCalories(
      weight: weight,
      height: height,
      age: age,
      gender: gender,
      goal: goal,
      activityLevel: activityLevel,
    );

    final targetWater = HealthCalculator.calculateTargetWater(
      weight: weight,
      activityLevel: activityLevel,
    );

    final Map<String, dynamic> data = {
      'uid': uid,
      'email': email,
      'name': profileData['name'],
      'age': age,
      'gender': gender,
      'height': height,
      'weight': weight,
      'goal': goal,
      'activityLevel': activityLevel,
      'foodPreference': profileData['foodPreference'],
      'allergies': profileData['allergies'],
      'targetCalories': targetCalories,
      'targetWater': targetWater,
      'isProfileCompleted': true,
      'updatedAt': FieldValue.serverTimestamp(),
    };

    final docRef = _usersCollection.doc(uid);
    final docSnap = await docRef.get();
    if (!docSnap.exists) {
      data['createdAt'] = FieldValue.serverTimestamp();
    }

    await docRef.set(data, SetOptions(merge: true));
  }

  // Retrieve user profile
  Future<Map<String, dynamic>?> getUserProfile(String uid) async {
    final doc = await _usersCollection.doc(uid).get();
    return doc.data();
  }
}
