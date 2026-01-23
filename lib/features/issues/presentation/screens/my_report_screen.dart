import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/issues_controller.dart';
import '../widgets/issue_card.dart';

class MyReportsScreen extends ConsumerWidget {
  const MyReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = FirebaseAuth.instance.currentUser;
    // Utilize the provider we already defined in the controller
    final myIssuesAsync = ref.watch(myIssuesProvider);

    return Scaffold(
      backgroundColor: const Color(0xFF0A0E14),
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.orangeAccent, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          "PERSONAL SIGNAL LOG",
          style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: Colors.white,
              letterSpacing: 2
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1.0),
          child: Container(color: Colors.orangeAccent.withOpacity(0.1), height: 1.0),
        ),
      ),
      body: user == null
          ? _buildAccessDenied()
          : myIssuesAsync.when(
        data: (myIssues) {
          if (myIssues.isEmpty) return _buildEmptyState(context);

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
            itemCount: myIssues.length,
            physics: const BouncingScrollPhysics(),
            itemBuilder: (context, index) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: IssueCard(
                  key: ValueKey(myIssues[index].id),
                  issue: myIssues[index],
                ),
              );
            },
          );
        },
        loading: () => const Center(
          child: CircularProgressIndicator(color: Colors.orangeAccent, strokeWidth: 2),
        ),
        error: (err, stack) => _buildErrorState(err.toString()),
      ),
    );
  }



  Widget _buildAccessDenied() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.lock_person_outlined, color: Colors.orangeAccent.withOpacity(0.1), size: 80),
          const SizedBox(height: 16),
          const Text(
              "AUTH REQUIRED: System access denied.",
              style: TextStyle(color: Colors.white38, fontSize: 10, letterSpacing: 1)
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.wifi_off_rounded, color: Colors.redAccent, size: 40),
            const SizedBox(height: 12),
            Text(
                "SIGNAL INTERRUPTION: $error",
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white38, fontSize: 11, fontFamily: 'monospace')
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.radar_rounded, size: 80, color: Colors.white.withOpacity(0.05)),
            const SizedBox(height: 24),
            const Text(
              "NO ACTIVE SPARKS",
              style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 1),
            ),
            const SizedBox(height: 12),
            const Text(
              "Your initialized reports will appear here once synchronized with the global grid.",
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white38, fontSize: 12, height: 1.5),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: 180,
              height: 45,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    foregroundColor: Colors.orangeAccent,
                    side: const BorderSide(color: Colors.orangeAccent),
                    shape: const BeveledRectangleBorder()
                ),
                child: const Text("RETURN_TO_GRID", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}