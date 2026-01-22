import 'package:flutter/material.dart';
import '../../../../core/services/notification_service.dart';

class FollowChip extends StatefulWidget {
  final String category;

  const FollowChip({
    super.key,
    required this.category,
  });

  @override
  State<FollowChip> createState() => _FollowChipState();
}

class _FollowChipState extends State<FollowChip> {
  bool _isFollowing = false;
  bool _isLoading = false;

  final NotificationService _notificationService = NotificationService();

  Future<void> _toggleFollow(bool selected) async {
    setState(() => _isLoading = true);

    try {
      if (selected) {
        await _notificationService.subscribeToCategory(widget.category);
        _showSnackBar("Following updates for ${widget.category}");
      } else {
        await _notificationService.unsubscribeFromCategory(widget.category);
        _showSnackBar("Notifications disabled for ${widget.category}");
      }

      setState(() {
        _isFollowing = selected;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      _showSnackBar("Update failed: $e");
    }
  }

  void _showSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF161B22),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8.0),
      child: _isLoading
          ? const SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.orangeAccent),
      )
          : FilterChip(
        // Remove the default checkmark to keep the look clean
        showCheckmark: false,
        label: Text(widget.category),
        selected: _isFollowing,

        // New Design Palette
        selectedColor: Colors.orangeAccent,
        backgroundColor: const Color(0xFF161B22),

        labelStyle: TextStyle(
          color: _isFollowing ? Colors.black : Colors.white70,
          fontSize: 13,
          fontWeight: _isFollowing ? FontWeight.bold : FontWeight.normal,
        ),

        // Soft Rounded Borders
        shape: StadiumBorder(
          side: BorderSide(
            color: _isFollowing ? Colors.orangeAccent : Colors.white10,
            width: 1,
          ),
        ),

        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        onSelected: (bool selected) => _toggleFollow(selected),
      ),
    );
  }
}