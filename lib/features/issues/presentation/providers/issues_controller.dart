import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/services/notification_service.dart';
import '../../../../data/models/issue_model.dart';
import '../../../../data/repositories/issues_repository.dart';

// --- Providers ---

final issuesRepositoryProvider = Provider((ref) => IssuesRepository());

/// Real-time stream for the main community feed (Observer Grid)
final feedStreamProvider = StreamProvider.autoDispose<List<IssueModel>>((ref) {
  return ref.watch(issuesRepositoryProvider).getIssues();
});

/// Real-time stream for the "My Reports" screen
final myIssuesProvider = StreamProvider.autoDispose<List<IssueModel>>((ref) {
  final userId = FirebaseAuth.instance.currentUser?.uid;
  if (userId == null) return Stream.value([]);
  return ref.watch(issuesRepositoryProvider).getIssuesByUserId(userId);
});

/// Notification Service Provider
final notificationServiceProvider = Provider((ref) => NotificationService());

/// The main controller used by the UI to trigger actions
final issuesControllerProvider = StateNotifierProvider<IssuesController, AsyncValue<void>>((ref) {
  return IssuesController(
    ref.watch(issuesRepositoryProvider),
    ref.watch(notificationServiceProvider),
  );
});

// --- Controller Class ---

class IssuesController extends StateNotifier<AsyncValue<void>> {
  final IssuesRepository _repository;
  final NotificationService _notifications;

  IssuesController(this._repository, this._notifications) : super(const AsyncValue.data(null));

  // 1. ADD ISSUE (UPLINK SPARK)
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
      if (user == null) throw Exception("AUTH_REQUIRED: System access denied.");

      final userRef = FirebaseFirestore.instance.collection('users').doc(user.uid);
      final userDoc = await userRef.get();
      final userData = userDoc.data();

      // --- LEVEL UP LOGIC: PRE-UPDATE ---
      final int oldXP = userData?['reputation'] ?? 0;
      final int oldLevel = (oldXP ~/ 30) + 1; // Level increases every 3 reports (30 XP)

      String displayName = "Observer";
      if (userData != null) {
        if (userData['isAnonymous'] == true) {
          displayName = "Anonymous";
        } else if (userData['name'] != null && userData['name'].toString().isNotEmpty) {
          displayName = userData['name'];
        }
      }

      // Create the record in Firestore
      await _repository.createIssue(
        title: title,
        description: description,
        category: category,
        latitude: latitude,
        longitude: longitude,
        imageUrl: imageURL,
        userId: user.uid,
        userName: displayName,
      );

      // Auto-subscribe the reporter to the category topic
      await _notifications.subscribeToCategory(category);

      // Update user reputation points (+10 XP per report)
      await userRef.update({
        'reputation': FieldValue.increment(10),
      });

      // --- LEVEL UP LOGIC: POST-UPDATE ---
      final int newXP = oldXP + 10;
      final int newLevel = (newXP ~/ 30) + 1;

      if (newLevel > oldLevel) {
        // This triggers the promotion!
        // Note: In a real app, you'd use a separate state or event bus
        // to show the LevelUpOverlay in the UI layer.
        print("PROMOTION_DETECTED: Level $newLevel reached.");
      }
    });
  }

  // 2. TOGGLE UPVOTE (SIGNAL BOOST)
  Future<void> toggleUpvote(String issueId, String authorId) async {
    final voterId = FirebaseAuth.instance.currentUser?.uid;
    if (voterId == null) return;

    try {
      await _repository.upvoteIssue(issueId, authorId, voterId);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  // 3. POST COMMENT (INTEL FEED)
  Future<void> postComment(String issueId, String text) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      final userData = userDoc.data();

      String displayName = userData?['name'] ?? "User";

      await _repository.addComment(
        issueId: issueId,
        userId: user.uid,
        userName: displayName,
        text: text,
      );
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  // 4. DELETE ISSUE (PURGE SIGNAL)
  Future<void> deleteIssue(String issueId) async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return;

    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _repository.deleteIssue(issueId, userId));
  }

  // 5. UPDATE ISSUE (REVISE INTEL)
  Future<void> updateIssue({
    required String issueId,
    required String title,
    required String description,
  }) async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return;

    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      await FirebaseFirestore.instance.collection('issues').doc(issueId).update({
        'title': title,
        'description': description,
      });
    });
  }
}