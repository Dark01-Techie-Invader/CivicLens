import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../data/models/issue_model.dart';
import '../../../issues/presentation/widgets/issue_card.dart';
import '../../../issues/presentation/providers/issues_controller.dart';
import '../../../issues/presentation/widgets/settings_drawer.dart';
import '../../widgets/level_up_overlay.dart';

final userProfileProvider = StreamProvider.autoDispose<DocumentSnapshot>((ref) {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) return const Stream.empty();
  return FirebaseFirestore.instance.collection('users').doc(user.uid).snapshots();
});

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  Future<void> syncLegacyXP(WidgetRef ref, int reportCount) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    await FirebaseFirestore.instance.collection('users').doc(user.uid).update({
      'reputation': reportCount * 10,
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = FirebaseAuth.instance.currentUser;
    final myIssuesAsync = ref.watch(myIssuesProvider);

    // REAL-TIME LEVEL LISTENER
    ref.listen<AsyncValue<DocumentSnapshot>>(
      userProfileProvider,
          (previous, next) {
        if (previous?.value != null && next.value != null) {
          final oldData = previous!.value!.data() as Map<String, dynamic>?;
          final newData = next.value!.data() as Map<String, dynamic>?;

          if (oldData != null && newData != null) {
            int oldRep = oldData['reputation'] ?? 0;
            int newRep = newData['reputation'] ?? 0;

            int oldLevel = (oldRep ~/ 30) + 1;
            int newLevel = (newRep ~/ 30) + 1;

            if (newLevel > oldLevel) {
              // LAUNCH THE AESTHETIC OVERLAY CINEMATICALLY
              showGeneralDialog(
                context: context,
                barrierDismissible: false,
                barrierColor: Colors.black.withOpacity(0.5),
                transitionDuration: const Duration(milliseconds: 400),
                pageBuilder: (context, _, __) => LevelUpOverlay(newLevel: newLevel),
              );
            }
          }
        }
      },
    );

    return Scaffold(
      backgroundColor: const Color(0xFF0A0E14),
      endDrawer: const TacticalSettingsDrawer(),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.sync, color: Colors.blueGrey, size: 18),
            onPressed: () => syncLegacyXP(ref, myIssuesAsync.asData?.value.length ?? 0),
          ),
          Builder(
            builder: (context) => IconButton(
              icon: const Icon(Icons.tune_rounded, color: Colors.orangeAccent),
              onPressed: () => Scaffold.of(context).openEndDrawer(),
            ),
          ),
        ],
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance.collection('users').doc(user?.uid).snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: Colors.orangeAccent));

          final userData = snapshot.data?.data() as Map<String, dynamic>?;
          final reputation = userData?['reputation'] ?? 0;

          return SingleChildScrollView(
            child: Column(
              children: [
                _buildUserHeader(userData?['name'] ?? 'USER', userData?['username'] ?? 'MEMBER', reputation),
                const SizedBox(height: 30),
                _buildAgentInfo(userData?['dob'] ?? 'N/A'),
                const SizedBox(height: 30),
                _buildStatsRow(myIssuesAsync, reputation),
                const SizedBox(height: 40),
                _buildActivitySection(myIssuesAsync),
              ],
            ),
          );
        },
      ),
    );
  }

  // Helper widgets remain as you defined them...
  Widget _buildUserHeader(String name, String username, int reputation) {
    return Column(
      children: [
        const CircleAvatar(
          radius: 45,
          backgroundColor: Color(0xFF161B22),
          child: Icon(Icons.person_rounded, size: 50, color: Colors.orangeAccent),
        ),
        const SizedBox(height: 20),
        Text("@${username.toUpperCase()}", style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Colors.orangeAccent)),
        Text(name.toUpperCase(), style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 12)),
      ],
    );
  }

  Widget _buildAgentInfo(String dob) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(color: const Color(0xFF161B22), border: Border.all(color: Colors.white10), borderRadius: BorderRadius.circular(12)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _buildInfoItem("JOIN_DATE", dob),
          _buildInfoItem("STATUS", "VERIFIED"),
        ],
      ),
    );
  }

  Widget _buildInfoItem(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.orangeAccent, fontSize: 8, fontWeight: FontWeight.bold)),
        Text(value, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildStatsRow(AsyncValue<List<IssueModel>> issuesAsync, int reputation) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        children: [
          _buildStatCard("FILED REPORTS", "${issuesAsync.asData?.value.length ?? 0}", Icons.assignment_late_outlined),
          const SizedBox(width: 16),
          _buildStatCard("COMMUNITY XP", "$reputation", Icons.bolt_rounded),
        ],
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: const Color(0xFF161B22), borderRadius: BorderRadius.circular(15), border: Border.all(color: Colors.orangeAccent.withOpacity(0.1))),
        child: Column(
          children: [
            Icon(icon, color: Colors.orangeAccent, size: 24),
            const SizedBox(height: 12),
            Text(value, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Colors.white)),
            Text(title, style: const TextStyle(color: Colors.white38, fontSize: 9, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Widget _buildActivitySection(AsyncValue<List<IssueModel>> issuesAsync) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(color: Color(0xFF161B22), borderRadius: BorderRadius.vertical(top: Radius.circular(35))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("RECENT ACTIVITY", style: TextStyle(color: Colors.orangeAccent, fontWeight: FontWeight.bold, letterSpacing: 2)),
          const SizedBox(height: 24),
          issuesAsync.when(
            data: (issues) => ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: issues.length,
              itemBuilder: (context, index) => Padding(padding: const EdgeInsets.only(bottom: 16), child: IssueCard(issue: issues[index])),
            ),
            loading: () => const Center(child: CircularProgressIndicator(color: Colors.orangeAccent)),
            error: (e, _) => Text("ERROR: $e", style: const TextStyle(color: Colors.red)),
          ),
          const SizedBox(height: 100),
        ],
      ),
    );
  }
}