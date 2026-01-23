import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../data/models/user_model.dart';

final leaderboardProvider = StreamProvider<List<UserModel>>((ref) {
  return FirebaseFirestore.instance
      .collection('users')
      .orderBy('reputation', descending: true) // Sorts by XP
      .limit(20)
      .snapshots()
      .map((snapshot) => snapshot.docs
      .map((doc) => UserModel.fromMap(doc.data(), doc.id))
      .toList());
});