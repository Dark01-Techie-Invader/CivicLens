import 'dart:math' as math;
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:geolocator/geolocator.dart';

import '../../../../data/models/issue_model.dart';
import '../providers/issues_controller.dart';

class MapGridScreen extends ConsumerStatefulWidget {
  const MapGridScreen({super.key});

  @override
  ConsumerState<MapGridScreen> createState() => _MapGridScreenState();
}

class _MapGridScreenState extends ConsumerState<MapGridScreen> with TickerProviderStateMixin {
  late AnimationController _radarController;
  final MapController _mapController = MapController();
  final TextEditingController _searchController = TextEditingController();

  bool _isBooting = true;
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    _radarController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();

    Future.delayed(const Duration(milliseconds: 1500), () {
      if (mounted) setState(() => _isBooting = false);
    });
  }

  // --- CORE UTILITIES ---

  Future<void> _searchLocation(String query) async {
    if (query.isEmpty) return;
    setState(() => _isSearching = true);
    try {
      final url = Uri.parse('https://nominatim.openstreetmap.org/search?q=$query&format=json&limit=1');
      final response = await http.get(url, headers: {'User-Agent': 'CivicLens_App'});

      if (response.statusCode == 200) {
        final List data = json.decode(response.body);
        if (data.isNotEmpty) {
          final lat = double.parse(data[0]['lat']);
          final lon = double.parse(data[0]['lon']);
          _mapController.move(LatLng(lat, lon), 14.0);
          FocusScope.of(context).unfocus();
        }
      }
    } catch (e) {
      debugPrint("Search failed: $e");
    } finally {
      setState(() => _isSearching = false);
    }
  }

  void _zoom(double delta) {
    final newZoom = _mapController.camera.zoom + delta;
    _mapController.move(_mapController.camera.center, newZoom);
  }

  Future<void> _locateMe() async {
    final pos = await Geolocator.getCurrentPosition();
    _mapController.move(LatLng(pos.latitude, pos.longitude), 16.0);
  }

  void _showIssueDetails(IssueModel issue) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true, // Allows the sheet to expand for the image
      backgroundColor: const Color(0xFF0A0E14),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: Colors.white10, width: 1),
      ),
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Tactical Drag Handle
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 12),
                height: 4, width: 40,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            // 1. IMAGE DISPLAY
            Container(
              height: 250,
              width: double.infinity,
              margin: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white10),
                color: Colors.black,
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.network(
                  issue.imageURL,
                  fit: BoxFit.cover,
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return const Center(
                      child: CircularProgressIndicator(
                        color: Colors.orangeAccent,
                        strokeWidth: 2,
                      ),
                    );
                  },
                  errorBuilder: (context, error, stackTrace) => const Center(
                    child: Icon(Icons.broken_image_outlined, color: Colors.white24),
                  ),
                ),
              ),
            ),

            // 2. DATA FIELDS
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        issue.category.toUpperCase(),
                        style: TextStyle(
                          color: issue.statusColor,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 2,
                        ),
                      ),
                      Text(
                        "ID: ${issue.id.substring(0, 8)}",
                        style: const TextStyle(color: Colors.white24, fontSize: 9, fontFamily: 'monospace'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    issue.title,
                    style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    issue.description,
                    style: const TextStyle(color: Colors.white70, fontSize: 14, height: 1.5),
                  ),
                  const SizedBox(height: 30),

                  // 3. ACTION BUTTON
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orangeAccent,
                        foregroundColor: Colors.black,
                        shape: const BeveledRectangleBorder(),
                      ),
                      onPressed: () => Navigator.pop(context),
                      child: const Text("Done", style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(height: 30),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final issuesAsync = ref.watch(feedStreamProvider);

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: const MapOptions(
              initialCenter: LatLng(-1.286, 36.817),
              initialZoom: 13.0,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png',
                subdomains: const ['a', 'b', 'c', 'd'],
              ),

              // Animated Radar Layer
              Positioned.fill(
                child: AnimatedBuilder(
                  animation: _radarController,
                  builder: (context, _) => CustomPaint(
                    painter: _RadarPainter(angle: _radarController.value * 2 * math.pi),
                  ),
                ),
              ),

              // Interactive Marker Layer
              MarkerLayer(
                markers: issuesAsync.when(
                  data: (issues) => issues.map((issue) => Marker(
                    point: LatLng(issue.latitude, issue.longitude),
                    width: 45, height: 45,
                    child: GestureDetector(
                      onTap: () => _showIssueDetails(issue),
                      child: _GlowingSpark(color: issue.statusColor),
                    ),
                  )).toList(),
                  loading: () => [],
                  error: (_, __) => [],
                ),
              ),
            ],
          ),

          // --- UI OVERLAYS ---
          _buildTopSearch(),
          _buildSideControls(),
          if (!_isBooting) _buildBottomHUD(issuesAsync.value?.length ?? 0),
          if (_isBooting) _buildBootScreen(),
        ],
      ),
    );
  }

  // --- COMPONENT BUILDERS ---

  Widget _buildTopSearch() {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.black87,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.orangeAccent.withOpacity(0.2)),
          ),
          child: TextField(
            controller: _searchController,
            onSubmitted: _searchLocation,
            style: const TextStyle(color: Colors.white, fontSize: 13, fontFamily: 'monospace'),
            decoration: InputDecoration(
              hintText: "Search sector...",
              hintStyle: const TextStyle(color: Colors.white24),
              prefixIcon: const Icon(Icons.radar, color: Colors.orangeAccent, size: 18),
              suffixIcon: _isSearching
                  ? const Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator(strokeWidth: 2))
                  : IconButton(icon: const Icon(Icons.search, color: Colors.white), onPressed: () => _searchLocation(_searchController.text)),
              border: InputBorder.none,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSideControls() {
    return Positioned(
      right: 20,
      top: MediaQuery.of(context).size.height * 0.3,
      child: Column(
        children: [
          _navBtn(Icons.add, () => _zoom(1)),
          const SizedBox(height: 8),
          _navBtn(Icons.remove, () => _zoom(-1)),
          const SizedBox(height: 20),
          _navBtn(Icons.my_location, _locateMe, color: Colors.orangeAccent),
        ],
      ),
    );
  }

  Widget _navBtn(IconData icon, VoidCallback tap, {Color color = Colors.white}) {
    return Container(
      decoration: BoxDecoration(color: Colors.black87, border: Border.all(color: color.withOpacity(0.3)), borderRadius: BorderRadius.circular(8)),
      child: IconButton(icon: Icon(icon, color: color, size: 20), onPressed: tap),
    );
  }

  Widget _buildBottomHUD(int count) {
    return Positioned(
      bottom: 40, left: 20,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(color: Colors.black, border: Border.all(color: Colors.orangeAccent)),
        child: Text("SIGNALS DETECTED: $count", style: const TextStyle(color: Colors.orangeAccent, fontSize: 9, fontFamily: 'monospace')),
      ),
    );
  }

  Widget _buildBootScreen() {
    return Container(
      color: Colors.black,
      child: const Center(child: Text("Syncing grid...", style: TextStyle(color: Colors.orangeAccent, letterSpacing: 4))),
    );
  }
}

// --- VISUAL ELEMENTS ---

class _RadarPainter extends CustomPainter {
  final double angle;
  _RadarPainter({required this.angle});
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final paint = Paint()
      ..shader = SweepGradient(
        colors: [Colors.orangeAccent.withOpacity(0.1), Colors.transparent],
        transform: GradientRotation(angle),
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawCircle(center, size.width * 0.8, paint);
  }
  @override bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class _GlowingSpark extends StatelessWidget {
  final Color color;
  const _GlowingSpark({required this.color});
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color, shape: BoxShape.circle,
        boxShadow: [BoxShadow(color: color, blurRadius: 12, spreadRadius: 2)],
      ),
      margin: const EdgeInsets.all(12),
    );
  }
}