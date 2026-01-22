import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../../../data/models/issue_model.dart';

class IssueDetailScreen extends StatefulWidget {
  final IssueModel issue;

  const IssueDetailScreen({super.key, required this.issue});

  @override
  State<IssueDetailScreen> createState() => _IssueDetailScreenState();
}

class _IssueDetailScreenState extends State<IssueDetailScreen> {
  final TextEditingController _commentController = TextEditingController();
  final FocusNode _commentFocus = FocusNode();
  bool _isUplinking = false;

  late bool _isUpvoted;
  late int _upvoteCount;

  Map<String, dynamic>? _replyingTo;

  @override
  void initState() {
    super.initState();
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    _isUpvoted = widget.issue.upvotedBy.contains(currentUserId);
    _upvoteCount = widget.issue.upvotes;
  }

  @override
  void dispose() {
    _commentController.dispose();
    _commentFocus.dispose();
    super.dispose();
  }

  // --- LOGIC: TOGGLE UPVOTE ---
  Future<void> _toggleUpvote() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    HapticFeedback.mediumImpact();
    setState(() {
      if (_isUpvoted) {
        _isUpvoted = false;
        _upvoteCount--;
      } else {
        _isUpvoted = true;
        _upvoteCount++;
      }
    });

    final docRef = FirebaseFirestore.instance.collection('issues').doc(widget.issue.id);
    try {
      if (_isUpvoted) {
        await docRef.update({
          'upvotes': FieldValue.increment(1),
          'upvotedBy': FieldValue.arrayUnion([user.uid])
        });
      } else {
        await docRef.update({
          'upvotes': FieldValue.increment(-1),
          'upvotedBy': FieldValue.arrayRemove([user.uid])
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isUpvoted = !_isUpvoted;
          _isUpvoted ? _upvoteCount++ : _upvoteCount--;
        });
      }
    }
  }

  // --- LOGIC: DELETE ISSUE ---
  Future<void> _deleteIssue() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.uid != widget.issue.userId) return;

    try {
      await FirebaseFirestore.instance.collection('issues').doc(widget.issue.id).delete();
      if (mounted) {
        Navigator.pop(context); // Close dialog
        Navigator.pop(context); // Go back to Home
      }
    } catch (e) {
      debugPrint("Delete Error: $e");
    }
  }

  // --- LOGIC: UPDATE ISSUE ---
  Future<void> _updateIssue(String newTitle, String newDesc) async {
    try {
      await FirebaseFirestore.instance.collection('issues').doc(widget.issue.id).update({
        'title': newTitle,
        'description': newDesc,
      });
      setState(() {
        // We update local state if needed, though usually,
        // the Stream in the previous screen or a refresh handles this.
      });
    } catch (e) {
      debugPrint("Update Error: $e");
    }
  }

  // --- DIALOGS ---
  void _showDeleteConfirmation() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF161B22),
        title: const Text("Delete Report?", style: TextStyle(color: Colors.white)),
        content: const Text("This action cannot be undone.", style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("CANCEL")),
          TextButton(
            onPressed: _deleteIssue,
            child: const Text("DELETE", style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
  }

  void _showEditSheet() {
    final titleController = TextEditingController(text: widget.issue.title);
    final descController = TextEditingController(text: widget.issue.description);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF161B22),
      builder: (context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom, left: 20, right: 20, top: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("EDIT REPORT", style: TextStyle(color: Colors.orangeAccent, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            TextField(
              controller: titleController,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(labelText: "Title", labelStyle: TextStyle(color: Colors.white38)),
            ),
            TextField(
              controller: descController,
              maxLines: 3,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(labelText: "Description", labelStyle: TextStyle(color: Colors.white38)),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.orangeAccent),
              onPressed: () {
                _updateIssue(titleController.text, descController.text);
                Navigator.pop(context);
              },
              child: const Text("SAVE CHANGES", style: TextStyle(color: Colors.black)),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  // --- LOGIC: POST COMMENT ---
  Future<void> _postComment() async {
    final text = _commentController.text.trim();
    if (text.isEmpty) return;

    setState(() => _isUplinking = true);
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      final userData = userDoc.data();
      String displayName = userData?['name'] ?? "User";

      await FirebaseFirestore.instance
          .collection('issues')
          .doc(widget.issue.id)
          .collection('comments')
          .add({
        'text': text,
        'userId': user.uid,
        'userName': displayName,
        'timestamp': FieldValue.serverTimestamp(),
        'isReply': _replyingTo != null,
        'replyToName': _replyingTo?['userName'],
      });

      _commentController.clear();
      setState(() => _replyingTo = null);
      _commentFocus.unfocus();
    } finally {
      if (mounted) setState(() => _isUplinking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0E14),
      body: CustomScrollView(
        slivers: [
          _buildSliverAppBar(),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 120),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildMainInfo(),
                  const SizedBox(height: 20),
                  _buildStatusRow(),
                  const Divider(color: Colors.white10, height: 40),
                  _buildDescription(),
                  const SizedBox(height: 40),
                  _buildIntelHeader(),
                  const SizedBox(height: 20),
                  if (_replyingTo != null) _buildReplyCancelHeader(),
                  _buildCommentInput(),
                  _buildCommentList(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- UI COMPONENTS ---

  Widget _buildSliverAppBar() {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    final bool isCreator = widget.issue.userId == currentUserId;

    return SliverAppBar(
      expandedHeight: 400,
      pinned: true,
      backgroundColor: Colors.black,
      leading: _buildCircleButton(Icons.arrow_back_ios_new_rounded, () => Navigator.pop(context)),
      actions: [
        if (isCreator) ...[
          _buildCircleButton(Icons.edit_rounded, _showEditSheet),
          const SizedBox(width: 8),
          _buildCircleButton(Icons.delete_outline_rounded, _showDeleteConfirmation, color: Colors.redAccent),
          const SizedBox(width: 8),
        ],
        _buildCircleButton(
          _isUpvoted ? Icons.favorite : Icons.favorite_border,
          _toggleUpvote,
          color: _isUpvoted ? Colors.redAccent : Colors.white,
        ),
        const SizedBox(width: 12),
      ],
      flexibleSpace: FlexibleSpaceBar(
        background: widget.issue.imageURL != null && widget.issue.imageURL!.isNotEmpty
            ? Hero(
          tag: 'image_${widget.issue.id}',
          child: Image.network(widget.issue.imageURL!, fit: BoxFit.contain),
        )
            : Container(color: const Color(0xFF161B22), child: const Icon(Icons.image_not_supported, color: Colors.white10, size: 50)),
      ),
    );
  }

  // Rest of the UI Components (_buildMainInfo, _buildBadge, etc. remain unchanged from your original)
  // [Truncated for brevity, use your existing badge and info builders here]

  Widget _buildMainInfo() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(widget.issue.category.toUpperCase(),
          style: const TextStyle(color: Colors.orangeAccent, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 2)),
      const SizedBox(height: 8),
      Text(widget.issue.title,
          style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      Text("REPORTED BY: ${widget.issue.userName.toUpperCase()}",
          style: const TextStyle(color: Colors.white38, fontSize: 11, fontFamily: 'monospace')),
    ],
  );

  Widget _buildStatusRow() => Row(
    children: [
      _buildBadge(widget.issue.status.name.toUpperCase(), Colors.orangeAccent),
      const SizedBox(width: 12),
      _buildBadge("$_upvoteCount LIKES", Colors.redAccent, isGlow: _isUpvoted),
    ],
  );

  Widget _buildDescription() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text("FIELD OBSERVATIONS", style: TextStyle(color: Colors.white54, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1)),
      const SizedBox(height: 12),
      Text(widget.issue.description,
          style: const TextStyle(color: Colors.white70, fontSize: 15, height: 1.6)),
    ],
  );

  Widget _buildIntelHeader() => Row(
    children: [
      const Icon(Icons.forum_outlined, color: Colors.orangeAccent, size: 20),
      const SizedBox(width: 8),
      const Text("COMMUNITY INTEL",
          style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
      const Spacer(),
      StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('issues')
            .doc(widget.issue.id)
            .collection('comments')
            .snapshots(),
        builder: (context, snapshot) {
          final count = snapshot.data?.docs.length ?? 0;
          return Text("$count REPORTS", style: const TextStyle(color: Colors.white24, fontSize: 10, fontFamily: 'monospace'));
        },
      ),
    ],
  );

  Widget _buildReplyCancelHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.orangeAccent.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          const Icon(Icons.reply_rounded, color: Colors.orangeAccent, size: 14),
          const SizedBox(width: 8),
          Text("REPLYING TO: ${_replyingTo!['userName']}",
              style: const TextStyle(color: Colors.orangeAccent, fontSize: 10, fontWeight: FontWeight.bold)),
          const Spacer(),
          GestureDetector(
            onTap: () => setState(() => _replyingTo = null),
            child: const Icon(Icons.close, color: Colors.white24, size: 16),
          )
        ],
      ),
    );
  }

  Widget _buildCommentInput() => Container(
    margin: const EdgeInsets.only(bottom: 24),
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    decoration: BoxDecoration(
        color: const Color(0xFF161B22),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _replyingTo != null ? Colors.orangeAccent.withOpacity(0.3) : Colors.white.withOpacity(0.05))
    ),
    child: TextField(
      controller: _commentController,
      focusNode: _commentFocus,
      style: const TextStyle(color: Colors.white, fontSize: 14),
      decoration: InputDecoration(
        hintText: _replyingTo != null ? "REPLY TO ${_replyingTo!['userName']}..." : "Add comment...",
        hintStyle: const TextStyle(color: Colors.white10, fontSize: 12, letterSpacing: 1),
        border: InputBorder.none,
        suffixIcon: IconButton(
          icon: Icon(Icons.send_rounded, color: _isUplinking ? Colors.white10 : Colors.orangeAccent, size: 20),
          onPressed: _isUplinking ? null : _postComment,
        ),
      ),
    ),
  );

  Widget _buildCommentList() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('issues')
          .doc(widget.issue.id)
          .collection('comments')
          .orderBy('timestamp', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: Colors.orangeAccent));
        final comments = snapshot.data!.docs;

        if (comments.isEmpty) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: Center(child: Text("NO COMMUNICATIONS LOGGED", style: TextStyle(color: Colors.white10, fontSize: 10, letterSpacing: 2))),
          );
        }

        return ListView.builder(
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: comments.length,
          itemBuilder: (context, index) {
            final doc = comments[index];
            final data = doc.data() as Map<String, dynamic>;
            return _buildCommentTile(data, doc.id);
          },
        );
      },
    );
  }

  Widget _buildCommentTile(Map<String, dynamic> data, String commentId) {
    final Timestamp? ts = data['timestamp'] as Timestamp?;
    final String timeStr = ts != null ? DateFormat('HH:mm').format(ts.toDate()) : "--:--";
    final bool isReply = data['isReply'] ?? false;
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    final bool isMyComment = data['userId'] == currentUserId;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.02),
          borderRadius: BorderRadius.circular(8),
          border: Border(left: BorderSide(color: Colors.orangeAccent.withOpacity(0.3), width: 2))
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isReply)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text("↳ RE: ${data['replyToName']}",
                  style: const TextStyle(color: Colors.white24, fontSize: 9, fontFamily: 'monospace')),
            ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(data['userName']?.toUpperCase() ?? "AGENT",
                  style: const TextStyle(color: Colors.orangeAccent, fontSize: 11, fontWeight: FontWeight.bold)),
              Text(timeStr, style: const TextStyle(color: Colors.white10, fontSize: 10, fontFamily: 'monospace')),
            ],
          ),
          const SizedBox(height: 6),
          Text(data['text'] ?? "", style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.4)),
          const SizedBox(height: 10),
          Row(
            children: [
              GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _replyingTo = data);
                  _commentFocus.requestFocus();
                },
                child: const Text("REPLY", style: TextStyle(color: Colors.white24, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1)),
              ),
              if (isMyComment) ...[
                const SizedBox(width: 16),
                GestureDetector(
                  onTap: () {
                    try {
                      FirebaseFirestore.instance
                          .collection('issues')
                          .doc(widget.issue.id)
                          .collection('comments')
                          .doc(commentId)
                          .delete();
                      HapticFeedback.mediumImpact();
                    } catch (e) {
                      debugPrint("Delete Error: $e");
                    }
                  },
                  child: Text("DELETE",
                      style: TextStyle(color: Colors.redAccent.withOpacity(0.5), fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1)),
                ),
              ],
            ],
          )
        ],
      ),
    );
  }

  Widget _buildBadge(String text, Color color, {bool isGlow = false}) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(
      color: isGlow ? color.withOpacity(0.1) : Colors.transparent,
      border: Border.all(color: color.withOpacity(0.4)),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(text, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold)),
  );

  Widget _buildCircleButton(IconData icon, VoidCallback onTap, {Color color = Colors.white}) =>
      CircleAvatar(
        backgroundColor: Colors.black.withOpacity(0.5),
        child: IconButton(icon: Icon(icon, color: color, size: 18), onPressed: onTap),
      );
}