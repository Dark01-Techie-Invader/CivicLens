import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../data/models/issue_model.dart';
import '../providers/issues_controller.dart';
import '../../../auth/presentation/providers/auth_state_provider.dart';

class CommentsScreen extends ConsumerStatefulWidget {
  final IssueModel issue;
  const CommentsScreen({super.key, required this.issue});

  @override
  ConsumerState<CommentsScreen> createState() => _CommentsScreenState();
}

class _CommentsScreenState extends ConsumerState<CommentsScreen> {
  final _commentController = TextEditingController();
  Map<String, dynamic>? _replyingTo; // For the reply feature

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  // --- IMPROVED SUBMIT LOGIC ---
  void _submitComment() async {
    final text = _commentController.text.trim();
    if (text.isEmpty) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      // 1. Fetch the actual user name from the 'users' collection
      final userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      final userData = userDoc.data();

      // 2. Determine Display Name (Priority: Anonymous > Profile Name > "User")
      String finalName = "User";
      if (userData != null) {
        if (userData['isAnonymous'] == true) {
          finalName = "Anonymous";
        } else if (userData['name'] != null && userData['name'].toString().isNotEmpty) {
          finalName = userData['name'];
        }
      }

      final replyData = _replyingTo;

      // 3. Save to Firestore with the specific name
      await FirebaseFirestore.instance.collection('comments').add({
        'issueId': widget.issue.id,
        'text': text,
        'userId': user.uid,
        'userName': finalName, // Saved strictly as the fetched name
        'createdAt': FieldValue.serverTimestamp(),
        'isReply': replyData != null,
        'replyToName': replyData?['userName'],
        'replyToText': replyData?['text'],
      });

      _commentController.clear();
      setState(() => _replyingTo = null);
      FocusScope.of(context).unfocus();
    } catch (e) {
      debugPrint("Error submitting comment: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0E14),
      appBar: AppBar(
        backgroundColor: const Color(0xFF161B22),
        elevation: 0,
        title: Text(
          "Discussion: ${widget.issue.title}",
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: Colors.orangeAccent),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('comments')
                  .where('issueId', isEqualTo: widget.issue.id)
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) return const Center(child: Text("Error loading comments"));
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: Colors.orangeAccent));

                final docs = snapshot.data!.docs;

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  reverse: true,
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final data = docs[index].data() as Map<String, dynamic>;
                    return _buildCommentBubble(data);
                  },
                );
              },
            ),
          ),
          if (_replyingTo != null) _buildReplyPreview(),
          _buildInputArea(),
        ],
      ),
    );
  }

  Widget _buildCommentBubble(Map<String, dynamic> data) {
    // FIX: Removed 'Neighbor' fallback. Defaults to 'User' if name is null.
    final String name = data['userName'] ?? 'User';
    final String text = data['text'] ?? '';

    return GestureDetector(
      onLongPress: () {
        HapticFeedback.mediumImpact();
        setState(() => _replyingTo = data);
      },
      child: Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: Colors.orangeAccent.withOpacity(0.1),
              child: Text(name.isNotEmpty ? name[0].toUpperCase() : 'U',
                  style: const TextStyle(color: Colors.orangeAccent, fontSize: 11, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // --- NESTED REPLY UI ---
                  if (data['isReply'] == true)
                    Container(
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(8),
                        border: const Border(left: BorderSide(color: Colors.orangeAccent, width: 2)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(data['replyToName'] ?? "User",
                              style: const TextStyle(color: Colors.orangeAccent, fontSize: 10, fontWeight: FontWeight.bold)),
                          Text(data['replyToText'] ?? "",
                              maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white38, fontSize: 11)),
                        ],
                      ),
                    ),

                  Text(name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                  const SizedBox(height: 2),
                  Text(text, style: const TextStyle(color: Colors.white70, fontSize: 14, height: 1.4)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReplyPreview() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: const Color(0xFF1C222A),
      child: Row(
        children: [
          const Icon(Icons.reply, color: Colors.orangeAccent, size: 18),
          const SizedBox(width: 10),
          Expanded(child: Text("Replying to ${_replyingTo!['userName']}", style: const TextStyle(color: Colors.orangeAccent, fontSize: 12))),
          IconButton(icon: const Icon(Icons.close, size: 18, color: Colors.white24), onPressed: () => setState(() => _replyingTo = null))
        ],
      ),
    );
  }

  Widget _buildInputArea() {
    return Container(
      padding: EdgeInsets.only(
          left: 16, right: 8, top: 12,
          bottom: MediaQuery.of(context).padding.bottom + 12
      ),
      decoration: const BoxDecoration(
        color: Color(0xFF161B22),
        border: Border(top: BorderSide(color: Colors.white10)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _commentController,
              style: const TextStyle(color: Colors.white, fontSize: 14),
              decoration: const InputDecoration(
                hintText: "Type a message...",
                hintStyle: TextStyle(color: Colors.white24, fontSize: 14),
                border: InputBorder.none,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.send_rounded, color: Colors.orangeAccent),
            onPressed: _submitComment,
          ),
        ],
      ),
    );
  }
}