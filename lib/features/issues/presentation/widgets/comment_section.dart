import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';


class CommentSection extends ConsumerStatefulWidget {
  final String issueId;
  const CommentSection({super.key, required this.issueId});

  @override
  ConsumerState<CommentSection> createState() => _CommentSectionState();
}

class _CommentSectionState extends ConsumerState<CommentSection> {
  final _commentController = TextEditingController();
  Map<String, dynamic>? _replyingTo;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  // --- IMPROVED SEND LOGIC: STRICT NAME FETCHING ---
  void _sendComment() async {
    final text = _commentController.text.trim();
    if (text.isEmpty) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      // 1. Force fetch the latest user profile to get the real name
      final userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      final userData = userDoc.data();

      final bool isAnonymous = userData?['isAnonymous'] ?? false;

      // 2. Logic: If Not Anonymous, use 'name' field. If 'name' is empty, use 'User [ID]'
      String displayName = "User";
      if (isAnonymous) {
        displayName = "Anonymous";
      } else if (userData != null && userData['name'] != null && userData['name'].toString().isNotEmpty) {
        displayName = userData['name'];
      }

      final replyData = _replyingTo;

      // 3. Save to Firestore
      await FirebaseFirestore.instance.collection('comments').add({
        'issueId': widget.issueId,
        'text': text,
        'userId': user.uid,
        'userName': displayName, // THIS IS SAVED PERMANENTLY WITH THE COMMENT
        'createdAt': FieldValue.serverTimestamp(),
        'isReply': replyData != null,
        'replyToName': replyData?['userName'],
        'replyToText': replyData?['text'],
      });

      _commentController.clear();
      setState(() => _replyingTo = null);
      FocusScope.of(context).unfocus();
    } catch (e) {
      debugPrint("Error fetching name or sending: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(height: 32, color: Colors.white10),
        const Text(
            "COMMUNITY COMMENTS",
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.orangeAccent, letterSpacing: 1)
        ),
        const SizedBox(height: 20),

        StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('comments')
              .where('issueId', isEqualTo: widget.issueId)
              .orderBy('createdAt', descending: true)
              .snapshots(),
          builder: (context, snapshot) {
            if (!snapshot.hasData) return const LinearProgressIndicator(color: Colors.orangeAccent);

            final comments = snapshot.data!.docs;

            return ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: comments.length,
              itemBuilder: (context, index) {
                final data = comments[index].data() as Map<String, dynamic>;
                return _buildCommentItem(data);
              },
            );
          },
        ),

        const SizedBox(height: 24),
        if (_replyingTo != null) _buildReplyPreview(),
        _buildInputArea(),
      ],
    );
  }

  Widget _buildCommentItem(Map<String, dynamic> data) {
    // UI FIX: Directly pull 'userName' from the document.
    // If it's missing, we show 'User' instead of 'Neighbor'.
    final String commenterName = data['userName'] ?? 'User';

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
              radius: 18,
              backgroundColor: Colors.orangeAccent.withOpacity(0.1),
              child: Text(
                commenterName[0].toUpperCase(),
                style: const TextStyle(color: Colors.orangeAccent, fontSize: 12, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (data['isReply'] == true)
                    _buildNestedReplyUI(data),

                  // DISPLAY THE NAME
                  Text(
                      commenterName,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.white)
                  ),
                  const SizedBox(height: 4),
                  Text(
                      data['text'] ?? "",
                      style: const TextStyle(fontSize: 14, color: Colors.white70, height: 1.4)
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNestedReplyUI(Map<String, dynamic> data) {
    return Container(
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
    );
  }

  Widget _buildReplyPreview() {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.orangeAccent.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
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
    return TextField(
      controller: _commentController,
      style: const TextStyle(color: Colors.white, fontSize: 14),
      decoration: InputDecoration(
        hintText: "Write a comment...",
        hintStyle: TextStyle(color: Colors.white.withOpacity(0.2), fontSize: 14),
        suffixIcon: IconButton(icon: const Icon(Icons.send_rounded, color: Colors.orangeAccent), onPressed: _sendComment),
        filled: true,
        fillColor: const Color(0xFF161B22),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(25), borderSide: const BorderSide(color: Colors.white10)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(25), borderSide: const BorderSide(color: Colors.orangeAccent)),
      ),
    );
  }
}