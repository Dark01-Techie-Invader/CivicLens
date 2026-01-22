import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/models/issue_model.dart';
import '../../../data/repositories/issues_repository.dart';
import 'package:civic_lens/data/repositories/auth_repository.dart';
import '../../issues/presentation/providers/issues_controller.dart';


// Fetches only the issues reported by the logged-in user
final userIssuesProvider = StreamProvider.autoDispose<List<IssueModel>>((ref) {
  final user = ref.watch(authRepositoryProvider).currentUser;
  if (user == null) return Stream.value([]);

  return ref.watch(issuesRepositoryProvider).getIssuesByUserId(user.uid);
});

// Fetches the latest user data (for real-time points update)
final userStatsProvider = StreamProvider.autoDispose((ref) {
  final authRepo = ref.watch(authRepositoryProvider);
  return authRepo.getUserStream();
});