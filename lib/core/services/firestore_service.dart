import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import '../../models/user_model.dart';
import '../../models/health_metrics_model.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instanceFor(
    app: Firebase.app(),
    databaseId: 'ai-studio-c578e6c9-8cd4-4412-bd62-c325f63dac05',
  );


  // ── User Data ────────────────────────────────────────────────────────────

  Future<void> createUser(UserModel user) async {
    await _db.collection('users').doc(user.uid).set(user.toJson());
  }

  Future<void> updateUser(String uid, Map<String, dynamic> data) async {
    await _db.collection('users').doc(uid).update(data);
  }

  Future<void> incrementAiUsage(String userId) async {
    final now = DateTime.now();
    final today = "${now.year}-${now.month}-${now.day}";
    
    // First, check if we need to reset the count based on the day
    final userDoc = await _db.collection('users').doc(userId).get();
    final userData = userDoc.data();
    
    if (userData != null) {
      final lastDate = userData['lastAiUsageDate'] as String?;
      if (lastDate != today) {
        // New day, reset count to 1 and update date
        await _db.collection('users').doc(userId).update({
          'aiUsageCount': 1,
          'lastAiUsageDate': today,
        });
        return;
      }
    }

    // Same day, just increment
    await _db.collection('users').doc(userId).update({
      'aiUsageCount': FieldValue.increment(1),
      'lastAiUsageDate': today,
    });
    // Sync to stats
    await updateDailyStats(userId, aiQuestions: 1);
  }

  Future<UserModel?> getUser(String uid) async {
    final docSnap = await _db.collection('users').doc(uid).get();
    if (docSnap.exists && docSnap.data() != null) {
      return UserModel.fromJson(docSnap.data()!);
    }
    return null;
  }

  Stream<UserModel?> streamUser(String uid) {
    return _db.collection('users').doc(uid).snapshots().map((snap) {
      if (snap.exists && snap.data() != null) {
        return UserModel.fromJson(snap.data()!);
      }
      return null;
    });
  }

  // ── Maternal Health Tracker (NEW) ────────────────────────────────────────

  Future<void> saveHealthRecord(HealthRecord record) async {
    // Write to users/{uid}/health_records/{id}
    final colRef = _db.collection('users').doc(record.userId).collection('health_records');
    if (record.id != null) {
      await colRef.doc(record.id).set(record.toJson());
    } else {
      await colRef.add(record.toJson());
    }
  }

  Future<void> deleteHealthRecord(String userId, String recordId) async {
    await _db.collection('users').doc(userId).collection('health_records').doc(recordId).delete();
  }

  Stream<List<HealthRecord>> streamHealthRecords(String userId) {
    return _db
        .collection('users')
        .doc(userId)
        .collection('health_records')
        .orderBy('timestamp', descending: true)
        .limit(20)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => HealthRecord.fromJson(doc.data(), doc.id)).toList();
    });
  }

  // ── AI Analyses (NEW) ───────────────────────────────────────────────────
  
  Future<void> saveAiAnalysis(String userId, String type, String prompt, String response) async {
    await _db.collection('users').doc(userId).collection('ai_analyses').add({
      'type': type,
      'prompt': prompt,
      'response': response,
      'timestamp': DateTime.now().toIso8601String(),
    });
  }

  // ── Doctor Reports (NEW) ────────────────────────────────────────────────

  Future<void> saveDoctorReport(String userId, Map<String, dynamic> reportData) async {
    await _db.collection('users').doc(userId).collection('doctor_reports').doc(reportData['id']).set(reportData);
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> streamDoctorReports(String userId) {
    return _db
        .collection('users')
        .doc(userId)
        .collection('doctor_reports')
        .orderBy('timestamp', descending: true)
        .snapshots();
  }

  // ── Meal Logging ──────────────────────────────────────────────────────────

  Future<void> logMeal(String userId, dynamic meal) async {
    await _db.collection('users').doc(userId).collection('meals').add(meal.toJson());
  }

  Future<List<dynamic>> getTodayMeals(String userId) async {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    final snapshot = await _db
        .collection('users')
        .doc(userId)
        .collection('meals')
        .where('timestamp', isGreaterThan: startOfDay.toIso8601String())
        .where('timestamp', isLessThan: endOfDay.toIso8601String())
        .get();

    return snapshot.docs.map((doc) {
      final data = doc.data();
      data['id'] = doc.id;
      return data;
    }).toList();
  }

  Future<void> updateNutritionAchievement(String userId, DailyGoals goals) async {
    await _db.collection('users').doc(userId).update({
      'achievedToday': goals.toJson(),
    });
  }

  // ── Daily Stats tracking for Insights (NEW) ────────────────────────────────
  
  Future<void> updateDailyStats(String userId, {
    int? water, 
    int? kicks, 
    int? aiQuestions,
    Map<String, int>? nutrition,
  }) async {
    final now = DateTime.now();
    final today = "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
    final docRef = _db.collection('users').doc(userId).collection('daily_stats').doc(today);

    final Map<String, dynamic> data = {
      'timestamp': FieldValue.serverTimestamp(),
      'date': today,
    };

    if (water != null) data['water'] = water;
    if (kicks != null) data['kicks'] = FieldValue.increment(kicks);
    if (aiQuestions != null) data['ai_questions'] = FieldValue.increment(aiQuestions);
    if (nutrition != null) {
      data['protein'] = nutrition['protein'];
      data['iron'] = nutrition['iron'];
      data['calcium'] = nutrition['calcium'];
      data['calories'] = nutrition['calories'];
    }

    await docRef.set(data, SetOptions(merge: true));
  }

  Future<List<Map<String, dynamic>>> getWeeklyStats(String userId) async {
    final snapshot = await _db
        .collection('users')
        .doc(userId)
        .collection('daily_stats')
        .orderBy('date', descending: true)
        .limit(14)
        .get();

    return snapshot.docs.map((doc) => doc.data()).toList();
  }

  Future<void> logWater(String userId, int totalGlasses) async {
    await _db.collection('users').doc(userId).update({
      'achievedToday.water': totalGlasses,
    });
    
    // Sync to stats
    await updateDailyStats(userId, water: totalGlasses);
  }

  Future<UserModel?> getUserByEmail(String email) async {
    final query = await _db.collection('users').where('email', isEqualTo: email.toLowerCase()).limit(1).get();
    if (query.docs.isNotEmpty) {
      return UserModel.fromJson(query.docs.first.data());
    }
    return null;
  }

  // ── Partner Mode (Upgraded) ─────────────────────────────────────────────────────────
  
  Future<String> createPartnerInvitation(String userId, int currentWeek, String? dueDate) async {
    // Generate 6-digit code
    final random = (100000 + (900000 * (DateTime.now().millisecond / 1000))).toInt();
    final code = random.toString().padLeft(6, '0');

    await _db.collection('partners').doc(code).set({
      'motherId': userId,
      'currentWeek': currentWeek,
      'dueDate': dueDate,
      'createdAt': DateTime.now().toIso8601String(),
    });

    return code;
  }

  Future<Map<String, dynamic>?> validatePartnerCode(String code) async {
    final docSnap = await _db.collection('partners').doc(code).get();
    if (docSnap.exists) {
      return docSnap.data();
    }
    return null;
  }

  Future<void> linkPartnerByCode(String partnerUserId, String motherId) async {
    final batch = _db.batch();
    
    // Update Partner User
    batch.update(_db.collection('users').doc(partnerUserId), {
      'partnerId': motherId,
      'isPartnerAccount': true,
    });
    
    // Update Mother User
    batch.update(_db.collection('users').doc(motherId), {
      'partnerId': partnerUserId,
    });

    await batch.commit();
  }

  Future<void> linkPartnerAccount(String partnerUserId, String motherId) async {
    await linkPartnerByCode(partnerUserId, motherId);
  }

  Future<void> logKick(String userId) async {
    await _db.collection('users').doc(userId).update({
      'kicksToday': FieldValue.increment(1),
    });
    // Sync to stats
    await updateDailyStats(userId, kicks: 1);
  }

  Future<void> updateMood(String userId, String mood) async {
    await _db.collection('users').doc(userId).update({
      'mood': mood,
    });
    // Sync to stats
    await updateDailyStats(userId); // Just to ensure doc exists
  }

  Future<void> getPartnerData(String partnerId) async {
    // This was already here but I'll make sure we have a stream version
  }

  Stream<UserModel?> streamUserData(String userId) {
    return _db.collection('users').doc(userId).snapshots().map((snap) {
      if (snap.exists && snap.data() != null) {
        return UserModel.fromJson(snap.data()!);
      }
      return null;
    });
  }
}
