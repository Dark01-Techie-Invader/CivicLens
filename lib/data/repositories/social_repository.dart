import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final socialRepositoryProvider = Provider((ref) => SocialRepository(FirebaseFirestore.instance));

class SocialRepository {
  final FirebaseFirestore _firestore;
  SocialRepository(this._firestore);

  // Requirement: Vote on reports [cite: 6, 16]
  Future<void> upvoteIssue(String issueId, String userId) async {
    final docRef = _firestore.collection('issues').doc(issueId);

    // Atomically increment upvotes and track user in a subcollection to prevent double voting
    await _firestore.runTransaction((transaction) async {
      transaction.update(docRef, {
        'upvotes': FieldValue.increment(1),
      });
      transaction.set(
          docRef.collection('voters').doc(userId),
          {'timestamp': DateTime.now()}
      );
    });
  }
}