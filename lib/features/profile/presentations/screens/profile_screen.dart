import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Ensure these imports match your actual file paths
import '../../../../data/models/issue_model.dart';
import '../../../issues/presentation/widgets/issue_card.dart';
import '../../../issues/presentation/providers/issues_controller.dart';
import '../../../issues/presentation/widgets/settings_drawer.dart';


class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = FirebaseAuth.instance.currentUser;
    // Real-time stream of issues created by this user
    final myIssuesAsync = ref.watch(myIssuesProvider);

    return Scaffold(
      backgroundColor: const Color(0xFF0A0E14),
      endDrawer: const TacticalSettingsDrawer(),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
        actions: [
          Builder(
            builder: (context) => IconButton(
              icon: const Icon(Icons.tune_rounded, color: Colors.orangeAccent),
              onPressed: () => Scaffold.of(context).openEndDrawer(),
            ),
          ),
          const SizedBox(width: 10),
        ],
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance.collection('users').doc(user?.uid).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
                child: Text("CONNECTION ERROR", style: TextStyle(color: Colors.orangeAccent))
            );
          }
          if (!snapshot.hasData) {
            return const Center(
                child: CircularProgressIndicator(color: Colors.orangeAccent)
            );
          }

          final userData = snapshot.data?.data() as Map<String, dynamic>?;

          // Data mapping with defaults
          final name = userData?['name'] ?? 'CIVIC_USER';
          final username = userData?['username'] ?? 'NEW_MEMBER';
          final dob = userData?['dob'] ?? 'NOT_SET';
          final points = userData?['points'] ?? 0;

          return SingleChildScrollView(
            child: Column(
              children: [
                const SizedBox(height: 10),
                _buildUserHeader(name, username, points),
                const SizedBox(height: 30),

                _buildAgentInfo(dob),
                const SizedBox(height: 30),

                // Stats Row - Uses live counts from the issues stream
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: myIssuesAsync.when(
                    data: (issues) => Row(
                      children: [
                        _buildStatCard("Filed Reports", "${issues.length}", Icons.assignment_late_outlined),
                        const SizedBox(width: 16),
                        _buildStatCard("COMMUNITY XP", "$points", Icons.bolt_rounded),
                      ],
                    ),
                    loading: () => const Center(child: LinearProgressIndicator(color: Colors.orangeAccent)),
                    error: (_, __) => const Text("STAT_SYNC_ERROR", style: TextStyle(color: Colors.red, fontSize: 10)),
                  ),
                ),
                const SizedBox(height: 40),

                // Activity Section - Shows the actual reports
                _buildActivitySection(myIssuesAsync),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildUserHeader(String name, String username, int points) {
    return Column(
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.orangeAccent.withOpacity(0.2), width: 2),
              ),
            ),
            const CircleAvatar(
              radius: 45,
              backgroundColor: Color(0xFF161B22),
              child: Icon(Icons.person_rounded, size: 50, color: Colors.orangeAccent),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Text(
          "@${username.toUpperCase()}",
          style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              letterSpacing: 2,
              color: Colors.orangeAccent
          ),
        ),
        Text(
          name.toUpperCase(),
          style: TextStyle(
              color: Colors.white.withOpacity(0.5),
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.5
          ),
        ),
      ],
    );
  }

  Widget _buildAgentInfo(String dob) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 20),
      decoration: BoxDecoration(
        color: const Color(0xFF161B22),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _buildInfoItem("Date of joining", dob),
          Container(height: 30, width: 1, color: Colors.white10),
          _buildInfoItem("Account status:", "VERIFIED"),
        ],
      ),
    );
  }

  Widget _buildInfoItem(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.orangeAccent, fontSize: 8, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
      ],
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFF161B22),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: Colors.orangeAccent.withOpacity(0.1)),
        ),
        child: Column(
          children: [
            Icon(icon, color: Colors.orangeAccent, size: 24),
            const SizedBox(height: 12),
            Text(
                value,
                style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Colors.white)
            ),
            Text(
                title,
                style: const TextStyle(color: Colors.white38, fontSize: 9, fontWeight: FontWeight.bold)
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActivitySection(AsyncValue<List<IssueModel>> issuesAsync) {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 300),
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(
        color: Color(0xFF161B22),
        borderRadius: BorderRadius.vertical(top: Radius.circular(35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
              "RECENT ACTIVITY",
              style: TextStyle(color: Colors.orangeAccent, fontWeight: FontWeight.bold, letterSpacing: 2)
          ),
          const SizedBox(height: 24),
          issuesAsync.when(
            data: (issues) {
              if (issues.isEmpty) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.only(top: 40),
                    child: Text(
                        "NO RECENT ACTIVITY LOGGED",
                        style: TextStyle(color: Colors.white12, fontSize: 11, letterSpacing: 1)
                    ),
                  ),
                );
              }
              return ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: issues.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: IssueCard(issue: issues[index]),
                  );
                },
              );
            },
            loading: () => const Center(child: CircularProgressIndicator(color: Colors.orangeAccent)),
            error: (err, _) => Center(child: Text("ERROR: $err", style: const TextStyle(color: Colors.red, fontSize: 10))),
          ),
          const SizedBox(height: 100),
        ],
      ),
    );
  }
}