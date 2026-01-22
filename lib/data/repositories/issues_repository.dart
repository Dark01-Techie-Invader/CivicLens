import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/issue_model.dart';

class IssuesRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // 1. FETCH ALL ISSUES (Real-time)
  Stream<List<IssueModel>> getIssues() {
    return _firestore.collection('issues')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map((doc) => IssueModel.fromFirestore(doc)).toList());
  }

  // 2. CREATE NEW ISSUE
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
      'imageData': imageUrl, // Consistent field name
      'userId': userId,
      'userName': userName,
      'upvotes': 0,
      'upvotedBy': [],
      'status': 'pending',
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  // 3. FETCH USER SPECIFIC ISSUES
  Stream<List<IssueModel>> getIssuesByUserId(String userId) {
    return _firestore.collection('issues')
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snap) => snap.docs.map((doc) => IssueModel.fromFirestore(doc)).toList());
  }

  // 4. UPVOTE LOGIC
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

  // 5. ADD COMMENT
  Future<void> addComment({
    required String issueId,
    required String userId,
    required String userName,
    required String text,
  }) async {
    await _firestore
        .collection('issues')
        .doc(issueId)
        .collection('comments')
        .add({
      'userId': userId,
      'userName': userName,
      'text': text,
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  // 6. DELETE ISSUE (Author Security Check)
  Future<void> deleteIssue(String issueId, String userId) async {
    final doc = await _firestore.collection('issues').doc(issueId).get();

    if (doc.exists) {
      if (doc.get('userId') == userId) {
        // First delete the sub-collection comments to keep DB clean
        final comments = await _firestore.collection('issues').doc(issueId).collection('comments').get();
        for (var comment in comments.docs) {
          await comment.reference.delete();
        }
        // Then delete the main document
        await _firestore.collection('issues').doc(issueId).delete();
      } else {
        throw Exception("Unauthorized: You do not own this report.");
      }
    }
  }

  // 7. UPDATE ISSUE
  Future<void> updateIssue({
    required String issueId,
    required String userId,
    required String title,
    required String description,
  }) async {
    final doc = await _firestore.collection('issues').doc(issueId).get();

    if (doc.exists && doc.get('userId') == userId) {
      await _firestore.collection('issues').doc(issueId).update({
        'title': title,
        'description': description,
      });
    } else {
      throw Exception("Unauthorized: Update failed.");
    }
  }
}