import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../data/models/issue_model.dart';
import '../../../../data/repositories/issues_repository.dart';

// --- THE PROVIDERS (Global access for the UI) ---

// This defines the repository so the controller can use it
final issuesRepositoryProvider = Provider((ref) => IssuesRepository());

// Real-time stream for the main community feed
final feedStreamProvider = StreamProvider.autoDispose<List<IssueModel>>((ref) {
  return ref.watch(issuesRepositoryProvider).getIssues();
});

// Real-time stream for the "My Reports" screen
final myIssuesProvider = StreamProvider.autoDispose<List<IssueModel>>((ref) {
  final userId = FirebaseAuth.instance.currentUser?.uid;
  if (userId == null) return Stream.value([]);
  return ref.watch(issuesRepositoryProvider).getIssuesByUserId(userId);
});

// The main controller used by the UI to trigger actions
final issuesControllerProvider = StateNotifierProvider<IssuesController, AsyncValue<void>>((ref) {
  return IssuesController(ref.watch(issuesRepositoryProvider));
});

// --- THE CONTROLLER CLASS ---

class IssuesController extends StateNotifier<AsyncValue<void>> {
  final IssuesRepository _repository;

  IssuesController(this._repository) : super(const AsyncValue.data(null));

  // Function to add a report and award XP
  Future<void> addIssue({
    required String title,
    required String description,
    required String category,
    required double latitude,
    required double longitude,
    required String imageURL,
  }) async {
    state = const AsyncValue.loading();

    state = await AsyncValue.guard(() async {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception("AUTH_REQUIRED: Access denied.");

      // 1. Create the issue record in the 'issues' collection
      await _repository.createIssue(
        title: title,
        description: description,
        category: category,
        latitude: latitude,
        longitude: longitude,
        imageUrl: imageURL,
        userId: user.uid,
        userName: user.displayName ?? "Observer",
      );

      // 2. Award XP by incrementing 'reputation' in the 'users' collection
      await FirebaseFirestore.instance.collection('users').doc(user.uid).update({
        'reputation': FieldValue.increment(10),
        'totalReports': FieldValue.increment(1),
      });
    });
  }

  Future<void> toggleUpvote(String issueId, String authorId) async {
    final voterId = FirebaseAuth.instance.currentUser?.uid;
    if (voterId == null) return;
    try {
      await _repository.upvoteIssue(issueId, authorId, voterId);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  Future<void> deleteIssue(String issueId) async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return;
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _repository.deleteIssue(issueId, userId));
  }
}