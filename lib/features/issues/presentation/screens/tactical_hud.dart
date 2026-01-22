import 'dart:ui';
import 'package:flutter/material.dart';

class TacticalHUD extends StatefulWidget {
  final String label;
  const TacticalHUD({super.key, this.label = "SCANNING_GRID..."});

  @override
  State<TacticalHUD> createState() => _TacticalHUDState();
}

class _TacticalHUDState extends State<TacticalHUD> with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 4, sigmaY: 4), // Blurs the form behind it
        child: Container(
          color: Colors.black.withOpacity(0.7),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedBuilder(
                  animation: _pulseController,
                  builder: (context, child) {
                    return Container(
                      width: 90,
                      height: 90,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.orangeAccent.withOpacity(_pulseController.value),
                          width: 2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.orangeAccent.withOpacity(0.2 * _pulseController.value),
                            blurRadius: 30,
                            spreadRadius: 15,
                          )
                        ],
                      ),
                      child: const Center(
                        child: Icon(Icons.radar_rounded, color: Colors.orangeAccent, size: 40),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 30),
                Text(
                  widget.label,
                  style: const TextStyle(
                    color: Colors.orangeAccent,
                    fontFamily: 'monospace',
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 4,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  "ESTABLISHING_SECURE_UPLINK",
                  style: TextStyle(
                    color: Colors.white24,
                    fontFamily: 'monospace',
                    fontSize: 8,
                    letterSpacing: 1,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}