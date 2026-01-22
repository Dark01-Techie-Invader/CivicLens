import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../../../data/models/discussion_modal.dart';
import 'discussion_room_screen.dart';

class CommunityTalkScreen extends StatelessWidget {
  const CommunityTalkScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0E14),
      // extendBody ensures the FAB and Navbar don't cause white flickering
      extendBody: true,
      appBar: AppBar(
        centerTitle: false,
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("COMMUNITY HUB",
                style: TextStyle(
                    letterSpacing: 3,
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                    color: Colors.orangeAccent)),
            Text("Active Neighborhood Discussions",
                style: TextStyle(fontSize: 10, color: Colors.white38)),
          ],
        ),
      ),
      // SafeArea prevents the Welcome Header from being behind the AppBar
      body: SafeArea(
        child: Column(
          children: [
            _buildWelcomeHeader(),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: Row(
                children: [
                  Icon(Icons.sensors, color: Colors.orangeAccent, size: 14),
                  SizedBox(width: 8),
                  Text("LIVE DISCUSSIONS",
                      style: TextStyle(
                          color: Colors.white38,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1)),
                ],
              ),
            ),
            Expanded(child: _buildDiscussionList()),
          ],
        ),
      ),
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 90), // Spacing for TechNavbar
        child: FloatingActionButton.extended(
          onPressed: () => _showCreateDiscussionModal(context),
          backgroundColor: Colors.orangeAccent,
          icon: const Icon(Icons.add_comment_rounded, color: Colors.black),
          label: const Text("New discusion",
              style: TextStyle(
                  color: Colors.black,
                  fontWeight: FontWeight.bold,
                  fontSize: 12)),
        ),
      ),
    );
  }

  Widget _buildWelcomeHeader() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF161B22),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.orangeAccent.withOpacity(0.1)),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("Field Intelligence",
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold)),
          SizedBox(height: 8),
          Text("Start a topic or join an ongoing tactical discussion.",
              style: TextStyle(color: Colors.white60, fontSize: 13)),
        ],
      ),
    );
  }

  Widget _buildDiscussionList() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('discussions')
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(
              child: Text("SYNC ERROR",
                  style: TextStyle(color: Colors.redAccent, fontSize: 10)));
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
              child: CircularProgressIndicator(color: Colors.orangeAccent));
        }

        final docs = snapshot.data!.docs;
        if (docs.isEmpty) {
          return const Center(
              child: Text("No Discussions Yet!",
                  style: TextStyle(color: Colors.white10, letterSpacing: 2)));
        }

        return ListView.builder(
          // BOTTOM PADDING: Ensures the last item is not hidden by the TechNavbar
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 120),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final discussion = DiscussionModel.fromFirestore(docs[index]);
            return _buildTalkCard(context, discussion);
          },
        );
      },
    );
  }

  Widget _buildTalkCard(BuildContext context, DiscussionModel discussion) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF161B22),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.orangeAccent.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: const Icon(
              Icons.forum_outlined, color: Colors.orangeAccent, size: 20),
        ),
        title: Text(
          discussion.title,
          style: const TextStyle(
              color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('discussions')
                  .doc(discussion.id)
                  .collection('messages')
                  .orderBy('timestamp', descending: true)
                  .limit(1)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) {
                  final lastMsg = snapshot.data!.docs.first.data() as Map<
                      String,
                      dynamic>;
                  return Text(
                    "${lastMsg['senderName']}: ${lastMsg['text']}",
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.orangeAccent,
                        fontSize: 11,
                        fontStyle: FontStyle.italic),
                  );
                }
                return Text(
                  "Started by ${discussion.authorName}",
                  style: const TextStyle(color: Colors.white38, fontSize: 11),
                );
              },
            ),
          ],
        ),
        trailing: const Icon(
            Icons.chevron_right_rounded, color: Colors.white24),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) =>
                  DiscussionRoomScreen(
                    discussionId: discussion.id,
                    title: discussion.title,
                  ),
            ),
          );
        },
      ),
    );
  }

  void _showCreateDiscussionModal(BuildContext context) {
    final titleController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      // Make transparent to see our custom shape
      builder: (context) =>
          Container(
            // ADDED: Extra bottom padding to clear the TechNavbar (approx 90-100px)
            // plus the keyboard height when it's open
            padding: EdgeInsets.only(
                bottom: MediaQuery
                    .of(context)
                    .viewInsets
                    .bottom + 100,
                left: 20,
                right: 20,
                top: 20),
            decoration: const BoxDecoration(
              color: Color(0xFF161B22),
              borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("INITIALIZE_THREAD",
                    style: TextStyle(
                        color: Colors.orangeAccent,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 2)),
                const SizedBox(height: 20),
                TextField(
                  controller: titleController,
                  autofocus: true,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: "Enter Discussion Title...",
                    hintStyle: const TextStyle(color: Colors.white10),
                    filled: true,
                    fillColor: Colors.black,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                            color: Colors.orangeAccent.withOpacity(0.2))),
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orangeAccent),
                    onPressed: () async {
                      if (titleController.text.isNotEmpty) {
                        final user = FirebaseAuth.instance.currentUser;
                        await FirebaseFirestore.instance
                            .collection('discussions')
                            .add({
                          'title': titleController.text.trim(),
                          'authorName': user?.displayName ?? "Neighbor",
                          'authorId': user?.uid,
                          'createdAt': FieldValue.serverTimestamp(),
                          'category': 'GENERAL',
                        });
                        if (context.mounted) Navigator.pop(context);
                      }
                    },
                    child: const Text("Create", style: TextStyle(
                        color: Colors.black, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
    );
  }
}