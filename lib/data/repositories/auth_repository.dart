import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  // Pass both Auth and Firestore to the repository
  return AuthRepository(FirebaseAuth.instance, FirebaseFirestore.instance);
});

class AuthRepository {
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore; // Added Firestore

  AuthRepository(this._auth, this._firestore);

  Stream<User?> get authStateChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  // Sign In
  Future<void> signInWithEmail(String email, String password) async {
    await _auth.signInWithEmailAndPassword(email: email, password: password);
  }

  // Sign Up + Initialize User Document
  Future<void> signUpWithEmail(String email, String password) async {
    final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password
    );

    // Requirements: Initialize points to 0 for gamification
    if (credential.user != null) {
      await _firestore.collection('users').doc(credential.user!.uid).set({
        'email': email,
        'contributionPoints': 0,
        'createdAt': DateTime.now().millisecondsSinceEpoch,
      });
    }
  }

  // Real-time stream for Profile and Leaderboard
  Stream<Map<String, dynamic>> getUserStream() {
    final user = _auth.currentUser; // Fixed variable name
    if (user == null) return const Stream.empty();

    return _firestore
        .collection('users')
        .doc(user.uid)
        .snapshots()
        .map((doc) => doc.data() ?? {});
  }

  // Requirement: Points Update for Gamification
  Future<void> updateUserPoints(String uid, int pointsToAdd) async {
    await _firestore.collection('users').doc(uid).update({
      'contributionPoints': FieldValue.increment(pointsToAdd),
    });
  }


  Future<void> signOut() async {
    await _auth.signOut();
  }
}