import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/issue_model.dart';

class IssuesRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Stream<List<IssueModel>> getIssues() {
    return _firestore.collection('issues')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map((doc) => IssueModel.fromFirestore(doc)).toList());
  }

  Future<void> createIssue({
    required String title,
    required String description,
    required String category,
    required double latitude,
    required double longitude,
    required String? imageUrl,
    required String userId,
    required String userName,
  }) async {
    await _firestore.collection('issues').add({
      'title': title,
      'description': description,
      'category': category,
      'latitude': latitude,
      'longitude': longitude,
      'imageURL': imageUrl,
      'userId': userId,
      'userName': userName,
      'upvotes': 0,
      'upvotedBy': [],
      'status': 'pending',
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<IssueModel>> getIssuesByUserId(String userId) {
    return _firestore.collection('issues')
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snap) => snap.docs.map((doc) => IssueModel.fromFirestore(doc)).toList());
  }

  Future<void> upvoteIssue(String issueId, String authorId, String voterId) async {
    final issueRef = _firestore.collection('issues').doc(issueId);
    final doc = await issueRef.get();
    if (!doc.exists) return;

    final List upvotedBy = List.from(doc.get('upvotedBy') ?? []);
    final bool isRemoving = upvotedBy.contains(voterId);

    await issueRef.update({
      'upvotes': FieldValue.increment(isRemoving ? -1 : 1),
      'upvotedBy': isRemoving
          ? FieldValue.arrayRemove([voterId])
          : FieldValue.arrayUnion([voterId])
    });
  }

  Future<void> deleteIssue(String issueId, String userId) async {
    final docRef = _firestore.collection('issues').doc(issueId);
    final doc = await docRef.get();

    if (doc.exists && doc.get('userId') == userId) {
      WriteBatch batch = _firestore.batch();
      final comments = await docRef.collection('comments').get();
      for (var comment in comments.docs) {
        batch.delete(comment.reference);
      }
      batch.delete(docRef);
      await batch.commit();
    }
  }
}