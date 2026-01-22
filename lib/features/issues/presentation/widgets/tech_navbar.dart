import 'dart:ui';
import 'package:flutter/material.dart';

class TechNavbar extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTap;

  const TechNavbar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 30),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            height: 75,
            decoration: BoxDecoration(
              color: const Color(0xFF161B22).withOpacity(0.85),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: Colors.white.withOpacity(0.08),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildNavItem(Icons.explore_outlined, 0, "GRID"),
                _buildNavItem(Icons.home_filled, 1, "HOME"),
                _buildNavItem(Icons.leaderboard_rounded, 2, "RANK"),
                _buildNavItem(Icons.chat_bubble_outline_rounded, 3, "TALK"),
                _buildNavItem(Icons.person_outline_rounded, 4, "ME"),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // --- Nav Item Builder with Integrated Pulse ---
  Widget _buildNavItem(IconData icon, int index, String label) {
    final isSelected = currentIndex == index;

    return GestureDetector(
      onTap: () => onTap(index),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? Colors.orangeAccent.withOpacity(0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(15),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Only apply Pulse to the "GRID" (Index 0)
            index == 0
                ? _PulseIcon(icon: icon, isSelected: isSelected)
                : Icon(
              icon,
              size: 20,
              color: isSelected ? Colors.orangeAccent : Colors.white38,
            ),
            const SizedBox(height: 5),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.orangeAccent : Colors.white30,
                fontSize: 7.5,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// --- Pulse Animation Widget ---
class _PulseIcon extends StatefulWidget {
  final IconData icon;
  final bool isSelected;

  const _PulseIcon({required this.icon, required this.isSelected});

  @override
  State<_PulseIcon> createState() => _PulseIconState();
}

class _PulseIconState extends State<_PulseIcon> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return Container(
              width: 18 + (_controller.value * 12),
              height: 18 + (_controller.value * 12),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.orangeAccent.withOpacity(1 - _controller.value),
                  width: 1,
                ),
              ),
            );
          },
        ),
        Icon(
          widget.icon,
          size: 20,
          color: widget.isSelected ? Colors.orangeAccent : Colors.white38,
        ),
      ],
    );
  }
}