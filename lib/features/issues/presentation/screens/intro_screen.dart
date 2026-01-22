import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key});
  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen> with TickerProviderStateMixin {
  late PageController _pageController;
  late AnimationController _pulseController;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _pulseController = AnimationController(
        vsync: this,
        duration: const Duration(seconds: 4)
    )..repeat();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  void _goBack() {
    if (_currentPage > 0) {
      _pageController.previousPage(
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeInOut
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _currentPage == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _goBack();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF010101),
        body: Stack(
          children: [
            Positioned.fill(
              child: AnimatedBuilder(
                animation: Listenable.merge([_pageController, _pulseController]),
                builder: (context, child) {
                  double scrollPercent = _pageController.hasClients ? (_pageController.page ?? 0.0) : 0.0;
                  return CustomPaint(
                    painter: _ChainReactionPainter(
                      scrollPercent: scrollPercent,
                      pulse: _pulseController.value,
                    ),
                  );
                },
              ),
            ),

            PageView(
              controller: _pageController,
              onPageChanged: (i) => setState(() => _currentPage = i),
              children: [
                _buildText("A LONE VOICE", "It starts with one person noticing what is broken."),
                _buildText("THE CONNECTION", "The truth is shared. Two voices are harder to ignore."),
                _buildText("THE AWAKENING", "The message spreads. The neighborhood begins to watch."),
                _buildText("THE MOVEMENT", "A collective demand for a better city. We are many."),
                _buildText("THE RESOLUTION", "Every question raised brings the city closer to the light."),
              ],
            ),

            if (_currentPage > 0)
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: IconButton(
                    icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white30, size: 20),
                    onPressed: _goBack,
                  ),
                ),
              ),

            Positioned(
              bottom: 50, left: 40, right: 40,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildDots(),
                  _currentPage == 4 ? _buildStartBtn() : _buildNextBtn(),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildText(String title, String desc) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.only(left: 40.0, right: 40.0, top: 100.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w900, letterSpacing: 2)),
            const SizedBox(height: 12),
            SizedBox(width: 250, child: Text(desc, style: const TextStyle(color: Colors.white38, fontSize: 16, height: 1.4))),
          ],
        ),
      ),
    );
  }

  Widget _buildDots() {
    return Row(children: List.generate(5, (i) => Container(
      margin: const EdgeInsets.only(right: 8),
      width: _currentPage == i ? 12 : 6, height: 6,
      decoration: BoxDecoration(shape: BoxShape.circle, color: _currentPage == i ? const Color(0xFFFF8C00) : Colors.white12),
    )));
  }

  Widget _buildNextBtn() => TextButton(
      onPressed: () => _pageController.nextPage(duration: const Duration(milliseconds: 600), curve: Curves.easeOut),
      child: const Text("NEXT", style: TextStyle(color: Colors.white54, letterSpacing: 1.5))
  );

  Widget _buildStartBtn() => Container(
    decoration: BoxDecoration(border: Border.all(color: const Color(0xFFFF8C00), width: 2)),
    child: ElevatedButton(
      style: ElevatedButton.styleFrom(backgroundColor: Colors.transparent, shadowColor: Colors.transparent, foregroundColor: const Color(0xFFFF8C00)),
      onPressed: () => context.go('/login'),
      child: const Text("INITIALIZE", style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 2)),
    ),
  );
}

class _ChainReactionPainter extends CustomPainter {
  final double scrollPercent;
  final double pulse;
  final Color darkOrange = const Color(0xFFFF8C00);

  _ChainReactionPainter({required this.scrollPercent, required this.pulse});

  @override
  void paint(Canvas canvas, Size size) {
    final rand = math.Random(777);
    final groundY = size.height * 0.72;

    // 1. ATMOSPHERIC SCANLINES (Digital Noise)
    final noisePaint = Paint()..color = Colors.white.withOpacity(0.015)..strokeWidth = 1;
    for (int i = 0; i < 30; i++) {
      double y = (pulse * size.height + (i * 40)) % size.height;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), noisePaint);
    }

    // 2. HIGHLIGHTED PARALLAX SKYLINE (Sketchy Outlines)
    void drawBuildingLayer(double multiplier, Color color, double stroke, double opacity) {
      for (int i = 0; i < 6; i++) {
        double x = (i * size.width * 0.35) - (scrollPercent * size.width * multiplier);
        double h = 250 + (math.Random(i).nextDouble() * 300);

        final rect = Rect.fromLTWH(x, groundY - h, 140, h);
        final p = Paint()
          ..color = color.withOpacity(opacity)
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke;

        canvas.drawRect(rect, p);

        // Windows with internal "Mind Glow"
        if (multiplier > 0.1) {
          for (int w = 0; w < 3; w++) {
            double winY = groundY - h + 40 + (w * 70);
            _drawWindow(canvas, Offset(x + 70, winY), scrollPercent > (i + w) * 0.5);
          }
        }
      }
    }

    // Distant (Dim)
    drawBuildingLayer(0.08, Colors.white, 1.0, 0.05);
    // Mid (More Defined)
    drawBuildingLayer(0.18, darkOrange, 1.5, 0.15);
    // Foreground (The Vision Highlight)
    drawBuildingLayer(0.3, darkOrange, 2.5, 0.4);

    // 3. SCENE LOGIC (Your Stick Figure Chain Reaction)
    if (scrollPercent < 0.5) {
      _drawPerson(canvas, Offset(size.width * 0.5, groundY), true);
    }
    else if (scrollPercent < 1.5) {
      double t = (scrollPercent - 0.5).clamp(0, 1);
      _drawPerson(canvas, Offset(size.width * 0.3, groundY), true);
      _drawPerson(canvas, Offset(size.width * 0.7, groundY), t > 0.8);
      _drawTravelingOrb(canvas, Offset(size.width * 0.3, groundY - 60), Offset(size.width * 0.7, groundY - 60), t);
    }
    else if (scrollPercent < 2.5) {
      for (int i = 0; i < 5; i++) {
        _drawPerson(canvas, Offset(size.width * (0.15 + i * 0.17), groundY), true);
      }
    }
    else if (scrollPercent < 3.5) {
      for (int i = 0; i < 18; i++) {
        double x = (math.Random(i).nextDouble() * size.width);
        _drawPerson(canvas, Offset(x, groundY + 10), true, scale: 0.6);
      }
    }
    else {
      // SCREEN 5: EVOLUTION
      for (int i = 0; i < 60; i++) {
        double x = math.Random(i).nextDouble() * size.width;
        double progress = (pulse + i / 60) % 1.0;
        double currentY = groundY - (progress * size.height);
        Color ballColor = Color.lerp(darkOrange, Colors.cyanAccent, progress)!;
        _drawOrb(canvas, Offset(x, currentY), 1.0 - progress, size: 6, color: ballColor);
      }
    }
  }

  void _drawWindow(Canvas canvas, Offset pos, bool lit) {
    final p = Paint()..color = Colors.white.withOpacity(0.05)..style = PaintingStyle.stroke;
    canvas.drawRect(Rect.fromCenter(center: pos, width: 40, height: 50), p);
    if (lit) {
      // Small "Spark" Bulb inside window
      _drawOrb(canvas, pos, 0.3 + (math.sin(pulse * 10) * 0.2), size: 4, color: const Color(0xFFFFD700));
    }
  }

  void _drawPerson(Canvas canvas, Offset pos, bool hasLight, {double scale = 1.0}) {
    final p = Paint()..color = hasLight ? darkOrange : Colors.white.withOpacity(0.2)..style = PaintingStyle.stroke..strokeWidth = 2.0;
    // Hand-drawn Stick style
    canvas.drawCircle(Offset(pos.dx, pos.dy - 45 * scale), 9 * scale, p); // Head
    canvas.drawLine(Offset(pos.dx, pos.dy - 36 * scale), Offset(pos.dx, pos.dy - 10 * scale), p); // Body

    if (hasLight) {
      _drawOrb(canvas, Offset(pos.dx, pos.dy - 65 * scale), 0.8, size: 6 * scale, color: darkOrange);
    }
  }

  void _drawOrb(Canvas canvas, Offset pos, double opacity, {double size = 10, required Color color}) {
    canvas.drawCircle(pos, size * 4, Paint()..color = color.withOpacity(0.2 * opacity)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12));
    canvas.drawCircle(pos, size / 2, Paint()..color = Colors.white.withOpacity(opacity));
  }

  void _drawTravelingOrb(Canvas canvas, Offset start, Offset end, double t) {
    double x = start.dx + (end.dx - start.dx) * t;
    double y = start.dy + (math.sin(t * math.pi) * -120);
    _drawOrb(canvas, Offset(x, y), 1.0, color: darkOrange);
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => true;
}