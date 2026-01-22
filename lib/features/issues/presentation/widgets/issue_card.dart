import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../data/models/issue_model.dart';
import '../providers/issues_controller.dart';

class IssueCard extends ConsumerStatefulWidget {
  final IssueModel issue;

  const IssueCard({super.key, required this.issue});

  @override
  ConsumerState<IssueCard> createState() => _IssueCardState();
}

class _IssueCardState extends ConsumerState<IssueCard> {
  // Animation coordinates
  Offset _tiltOffset = Offset.zero;
  bool _isHovering = false;

  // Configuration for the "noticeable" tilt
  final double _maxTiltAngle = 0.15; // Strength of the tilt

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;
    final String currentUserId = currentUser?.uid ?? "";
    final bool isLiked = widget.issue.upvotedBy.contains(currentUserId);

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovering = true),
      onExit: (_) => setState(() {
        _isHovering = false;
        _tiltOffset = Offset.zero;
      }),
      child: GestureDetector(
        // Tracking touch/mouse movement for the 3D effect
        onPanUpdate: (details) => _handleTilt(details.localPosition),
        onPanEnd: (_) => _resetTilt(),
        onTapDown: (details) => _handleTilt(details.localPosition),
        onTapUp: (_) => _resetTilt(),
        onTapCancel: () => _resetTilt(),
        onTap: () {
          HapticFeedback.lightImpact();
          context.push('/details', extra: widget.issue);
        },
        child: TweenAnimationBuilder(
          duration: const Duration(milliseconds: 150),
          curve: Curves.easeOutCubic,
          tween: Tween<Offset>(begin: Offset.zero, end: _tiltOffset),
          builder: (context, Offset tilt, child) {
            return Transform(
              alignment: FractionalOffset.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.0012) // Perspective depth (The "3D" feel)
                ..rotateX(-tilt.dy)     // Rotation on Horizontal axis
                ..rotateY(tilt.dx),     // Rotation on Vertical axis
              child: child,
            );
          },
          child: _buildCardContent(isLiked, currentUserId),
        ),
      ),
    );
  }

  void _handleTilt(Offset localPosition) {
    final size = context.size;
    if (size == null) return;

    // Calculate percentage from center (-0.5 to 0.5)
    final xPercent = (localPosition.dx / size.width) - 0.5;
    final yPercent = (localPosition.dy / size.height) - 0.5;

    setState(() {
      _tiltOffset = Offset(xPercent * _maxTiltAngle, yPercent * _maxTiltAngle);
    });
  }

  void _resetTilt() {
    setState(() {
      _tiltOffset = Offset.zero;
    });
  }

  // --- UI CONTENT ---

  Widget _buildCardContent(bool isLiked, String currentUserId) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF161B22),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: _tiltOffset != Offset.zero
                ? Colors.orangeAccent.withOpacity(0.3)
                : Colors.white.withOpacity(0.05)
        ),
        boxShadow: [
          if (_tiltOffset != Offset.zero)
            BoxShadow(
              color: Colors.black.withOpacity(0.5),
              blurRadius: 20,
              offset: const Offset(0, 10),
            )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          _buildImageArea(),
          _buildTextArea(),
          const Divider(height: 1, color: Colors.white10),
          _buildActionBar(isLiked, currentUserId),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _buildStatusBadge(widget.issue.status.name.toUpperCase()),
          Text(
            widget.issue.category.toUpperCase(),
            style: const TextStyle(color: Colors.orangeAccent, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _buildImageArea() {
    return Hero(
      tag: 'image_${widget.issue.id}',
      child: Container(
        height: 220,
        width: double.infinity,
        color: Colors.black,
        child: widget.issue.imageURL != null && widget.issue.imageURL!.isNotEmpty
            ? Image.network(
          widget.issue.imageURL!,
          fit: BoxFit.contain,
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return const Center(child: CircularProgressIndicator(strokeWidth: 2, color: Colors.orangeAccent));
          },
          errorBuilder: (context, e, s) => _buildPlaceholder(),
        )
            : _buildPlaceholder(),
      ),
    );
  }

  Widget _buildTextArea() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.issue.title,
            style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text("Reported by ${widget.issue.userName}", style: const TextStyle(color: Colors.orangeAccent, fontSize: 10)),
          const SizedBox(height: 8),
          Text(
            widget.issue.description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white38, fontSize: 13, height: 1.4),
          ),
        ],
      ),
    );
  }

  Widget _buildActionBar(bool isLiked, String currentUserId) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Row(
        children: [
          _buildActionButton(
            onPressed: () {
              if (currentUserId.isEmpty) return;
              HapticFeedback.mediumImpact();
              ref.read(issuesControllerProvider.notifier).toggleUpvote(widget.issue.id, currentUserId);
            },
            icon: isLiked ? Icons.favorite : Icons.favorite_border,
            label: "${widget.issue.upvotes} Likes",
            color: isLiked ? Colors.redAccent : Colors.white24,
            isActive: isLiked,
          ),
          const SizedBox(width: 8),
          _buildActionButton(
            onPressed: () => context.push('/details', extra: widget.issue),
            icon: Icons.forum_outlined,
            label: "Comments",
            color: Colors.white24,
          ),
        ],
      ),
    );
  }

  // --- HELPERS ---

  Widget _buildStatusBadge(String status) {
    Color color = status == "RESOLVED" ? Colors.greenAccent : (status == "INPROGRESS" ? Colors.blueAccent : Colors.orangeAccent);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(4)),
      child: Text(status, style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.bold, fontFamily: 'monospace')),
    );
  }

  Widget _buildPlaceholder() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.image_not_supported_outlined, color: Colors.white10, size: 32),
          Text("No visual data", style: TextStyle(color: Colors.white10, fontSize: 10)),
        ],
      ),
    );
  }

  Widget _buildActionButton({required VoidCallback onPressed, required IconData icon, required String label, required Color color, bool isActive = false}) {
    return TextButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, color: color, size: 16),
      label: Text(label, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold)),
      style: TextButton.styleFrom(backgroundColor: isActive ? color.withOpacity(0.05) : Colors.transparent),
    );
  }
}