import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class LevelUpOverlay extends StatefulWidget {
  final int newLevel;
  final String rankName;

  const LevelUpOverlay({
    super.key,
    required this.newLevel,
    required this.rankName
  });

  @override
  State<LevelUpOverlay> createState() => _LevelUpOverlayState();
}

class _LevelUpOverlayState extends State<LevelUpOverlay> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 800));
    _scale = CurvedAnimation(parent: _controller, curve: Curves.elasticOut);

    _controller.forward();
    HapticFeedback.vibrate(); // Tactical vibration on promotion
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Stack(
        children: [
          // 1. Blurred Background
          BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(color: Colors.black.withOpacity(0.8)),
          ),

          // 2. Promotion Content
          Center(
            child: ScaleTransition(
              scale: _scale,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.verified_user_rounded, color: Colors.orangeAccent, size: 80),
                  const SizedBox(height: 20),
                  const Text(
                    "PROMOTION_DETECTION",
                    style: TextStyle(color: Colors.orangeAccent, letterSpacing: 4, fontFamily: 'monospace', fontSize: 12),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    "LEVEL ${widget.newLevel}",
                    style: TextStyle(color: Colors.white, fontSize: 40, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    widget.rankName.toUpperCase(),
                    style: TextStyle(color: Colors.orangeAccent.withOpacity(0.6), fontSize: 16, letterSpacing: 2),
                  ),
                  const SizedBox(height: 40),
                  // Decorative "Scanning" line
                  Container(width: 200, height: 1, color: Colors.orangeAccent.withOpacity(0.3)),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      side: const BorderSide(color: Colors.orangeAccent),
                    ),
                    child: const Text("ACKNOWLEDGE", style: TextStyle(color: Colors.orangeAccent)),
                  )
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}