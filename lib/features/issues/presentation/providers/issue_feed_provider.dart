import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../data/repositories/issues_repository.dart';
import '../../../../data/models/issue_model.dart';
import '../providers/issues_controller.dart'; // Access the issuesRepositoryProvider

/// This provider listens to the stream defined in the repository.
/// It uses the global repository provider for better resource management.
final issueFeedProvider = StreamProvider.autoDispose<List<IssueModel>>((ref) {
  final repository = ref.watch(issuesRepositoryProvider);
  return repository.getIssues();
});