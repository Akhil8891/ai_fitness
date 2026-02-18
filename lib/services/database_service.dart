import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class DatabaseService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<void> saveUserData({
    required String uid,
    required String name,
    required String email,
    required int age,
    required double weight,
    required double height,
    required String goal,
  }) async {
    try {
      await _db.collection('users').doc(uid).set({
        'uid': uid,
        'name': name,
        'email': email,
        'age': age,
        'weight': weight,
        'height': height,
        'goal': goal,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw e.toString();
    }
  }

  /// Save fitness goal configuration (height, weight, goal type)
  Future<void> saveFitnessGoal({
    required double height,
    required double weight,
    required int goalType, // 1 = Fat Loss, 2 = Muscle
  }) async {
    try {
      String? uid = _auth.currentUser?.uid;
      if (uid == null) throw 'User not logged in';

      await _db.collection('users').doc(uid).update({
        'goalHeight': height,
        'goalWeight': weight,
        'goalType': goalType,
        'goalSetAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw e.toString();
    }
  }

  /// Fetch current user's fitness goal data
  Future<Map<String, dynamic>?> getFitnessGoal() async {
    try {
      String? uid = _auth.currentUser?.uid;
      if (uid == null) return null;

      DocumentSnapshot doc = await _db.collection('users').doc(uid).get();
      if (!doc.exists) return null;

      Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
      return {
        'height': data['goalHeight'] ?? 0.0,
        'weight': data['goalWeight'] ?? 0.0,
        'goalType': data['goalType'] ?? 0,
      };
    } catch (e) {
      throw e.toString();
    }
  }
}