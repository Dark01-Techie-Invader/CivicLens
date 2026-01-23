import 'package:flutter/material.dart';
import 'dart:ui';
import 'dart:math' as math;

class LevelUpOverlay extends StatefulWidget {
  final int newLevel;
  const LevelUpOverlay({super.key, required this.newLevel});

  @override
  State<LevelUpOverlay> createState() => _LevelUpOverlayState();
}

class _LevelUpOverlayState extends State<LevelUpOverlay> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
        vsync: this,
        duration: const Duration(seconds: 4)
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent, // Important for the blur
      body: Stack(
        children: [
          // 1. Cinematic Background Blur
          BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
            child: Container(color: Colors.black.withOpacity(0.85)),
          ),

          // 2. Animated Radar Scan
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                return CustomPaint(painter: RadarPainter(_controller.value));
              },
            ),
          ),

          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Top Tactical Badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  decoration: BoxDecoration(
                      color: Colors.orangeAccent,
                      borderRadius: BorderRadius.circular(2)
                  ),
                  child: const Text(
                      "SQUAD_LEVEL_SYNCED",
                      style: TextStyle(
                          color: Colors.black,
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 3
                      )
                  ),
                ),

                const SizedBox(height: 40),

                // Level Number with Pulse Aura
                Stack(
                  alignment: Alignment.center,
                  children: [
                    // The Glowing Pulse
                    _buildPulseRing(),

                    Text(
                      "${widget.newLevel}",
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 140,
                          fontWeight: FontWeight.w100,
                          fontStyle: FontStyle.italic
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 10),
                const Text(
                    "REPUTATION CLEARANCE GRANTED",
                    style: TextStyle(
                        color: Colors.white,
                        letterSpacing: 6,
                        fontSize: 10,
                        fontFamily: 'monospace'
                    )
                ),

                const SizedBox(height: 80),

                // Aesthetic Data Stream (The "DNA" Bars)
                _buildDataStream(),

                const SizedBox(height: 60),

                // Acknowledgement Button
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.orangeAccent.withOpacity(0.5)),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text(
                        "RESUME MISSION",
                        style: TextStyle(
                            color: Colors.orangeAccent,
                            fontFamily: 'monospace',
                            fontSize: 12,
                            fontWeight: FontWeight.bold
                        )
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPulseRing() {
    return TweenAnimationBuilder(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(seconds: 2),
      curve: Curves.easeOut,
      builder: (context, double value, child) {
        return Container(
          width: 250 * value,
          height: 250 * value,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
                color: Colors.orangeAccent.withOpacity(1 - value),
                width: 1
            ),
          ),
        );
      },
    );
  }

  Widget _buildDataStream() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(20, (index) {
        bool isActive = index < 14;
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 2),
          width: 3,
          height: (index % 4 == 0) ? 25 : 12,
          color: isActive ? Colors.orangeAccent : Colors.white10,
        );
      }),
    );
  }
}

// Custom Painter for the Radar Effect
class RadarPainter extends CustomPainter {
  final double angle;
  RadarPainter(this.angle);

  @override
  void paint(Canvas canvas, Size size) {
    var center = size.center(Offset.zero);
    var radius = size.width * 0.4;

    var paint = Paint()
      ..color = Colors.orangeAccent.withOpacity(0.05)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    canvas.drawCircle(center, radius * 0.5, paint);
    canvas.drawCircle(center, radius, paint);

    var sweepPaint = Paint()
      ..shader = SweepGradient(
        colors: [Colors.transparent, Colors.orangeAccent.withOpacity(0.3)],
        stops: const [0.8, 1.0],
        transform: GradientRotation(angle * 2 * math.pi),
      ).createShader(Rect.fromCircle(center: center, radius: radius));

    canvas.drawCircle(center, radius, Paint()..shader = sweepPaint as Shader?);
  }

  @override
  bool shouldRepaint(RadarPainter oldDelegate) => true;
}