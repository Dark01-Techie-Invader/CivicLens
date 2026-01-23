import 'dart:io';
import 'dart:convert';
import 'package:civic_lens/features/issues/presentation/screens/tactical_hud.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:geolocator/geolocator.dart';
import '../providers/issues_controller.dart';
// Ensure this path is correct

class ReportIssueScreen extends ConsumerStatefulWidget {
  const ReportIssueScreen({super.key});

  @override
  ConsumerState<ReportIssueScreen> createState() => _ReportIssueScreenState();
}

class _ReportIssueScreenState extends ConsumerState<ReportIssueScreen> with TickerProviderStateMixin {
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  String _selectedCategory = 'Roads';
  XFile? _image;

  late AnimationController _scanController;
  late AnimationController _holoController;
  late Animation<double> _holoOpacity;
  late Animation<double> _holoScale;

  final List<String> _categories = ['Roads', 'Water', 'Waste', 'Safety', 'Lights'];

  final Map<String, IconData> _categoryIcons = {
    'Roads': Icons.add_road_rounded,
    'Water': Icons.water_drop_rounded,
    'Waste': Icons.delete_outline_rounded,
    'Safety': Icons.shield_outlined,
    'Lights': Icons.lightbulb_outline_rounded,
  };

  @override
  void initState() {
    super.initState();
    _scanController = AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat(reverse: true);
    _holoController = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));

    _holoOpacity = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.0), weight: 20),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.0), weight: 40),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.0), weight: 40),
    ]).animate(_holoController);

    _holoScale = CurvedAnimation(parent: _holoController, curve: Curves.easeOutBack);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _scanController.dispose();
    _holoController.dispose();
    super.dispose();
  }

  // --- LOGIC: LOCATION & UPLOAD ---

  Future<Position?> _getCurrentLocation() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return null;

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return null;
    }
    if (permission == LocationPermission.deniedForever) return null;

    return await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
      timeLimit: const Duration(seconds: 10),
    );
  }

  Future<String?> _uploadToImgBB(XFile image) async {
    try {
      final bytes = await image.readAsBytes();
      String base64Image = base64Encode(bytes);
      var response = await http.post(
        Uri.parse('https://api.imgbb.com/1/upload'),
        body: {
          'key': dotenv.env['IMGBB_API_KEY']!,
          'image': base64Image,
          'name': 'report_${DateTime.now().millisecondsSinceEpoch}',
        },
      );
      if (response.statusCode == 200) {
        final resData = jsonDecode(response.body);
        return resData['data']['url'];
      }
    } catch (e) {
      debugPrint("ImgBB Error: $e");
    }
    return null;
  }

  Future<void> _pickImage() async {
    final img = await ImagePicker().pickImage(source: ImageSource.camera, imageQuality: 70);
    if (img != null) {
      HapticFeedback.mediumImpact();
      setState(() => _image = img);
    }
  }

  void _onCategorySelected(String cat) {
    if (_selectedCategory != cat) {
      setState(() => _selectedCategory = cat);
      HapticFeedback.lightImpact();
      _holoController.forward(from: 0.0);
    }
  }

  // --- SUBMISSION LOGIC ---

  Future<void> _handleSubmission() async {
    if (_titleController.text.trim().isEmpty) {
      _showError("OBJECTIVE_REQUIRED: Provide a title.");
      return;
    }
    if (_image == null) {
      _showError("VISUAL REQUIRED: Evidence photo missing.");
      return;
    }

    HapticFeedback.heavyImpact();

    try {
      // 1. GPS Lock
      Position? position = await _getCurrentLocation();
      if (position == null) throw Exception("GPS Failure: Lock not established.");

      // 2. Image Uplink
      String? imageUrl = await _uploadToImgBB(_image!);
      if (imageUrl == null) throw Exception("Media transfer failed.");

      // 3. Grid Sync (This triggers the Loading HUD via Riverpod)
      await ref.read(issuesControllerProvider.notifier).addIssue(
        title: _titleController.text.trim(),
        description: _descController.text.trim(),
        category: _selectedCategory,
        imageURL: imageUrl,
        latitude: position.latitude,
        longitude: position.longitude,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Signal Synchronized"), backgroundColor: Colors.green),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      _showError(e.toString());
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.redAccent),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Watch the global controller state for loading status
    final controllerState = ref.watch(issuesControllerProvider);
    final bool isSyncing = controllerState is AsyncLoading;

    return Scaffold(
      backgroundColor: const Color(0xFF0A0E14),
      appBar: AppBar(
        title: const Text("Create spark"),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: isSyncing ? null : () => Navigator.pop(context),
        ),
      ),
      body: Stack(
        children: [
          // 1. MAIN FORM CONTENT
          SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildImagePickerSection(),
                const SizedBox(height: 30),
                _buildLabel("Sector category"),
                _buildCategoryChips(),
                const SizedBox(height: 30),
                _buildLabel("OBJECTIVE TITLE"),
                _buildTextField(_titleController, "Summary of incident..."),
                const SizedBox(height: 25),
                _buildLabel("Intel description"),
                _buildTextField(
                    _descController, "Detailed report...", maxLines: 4),
                const SizedBox(height: 40),
                _buildSubmitButton(isSyncing),
              ],
            ),
          ),


          if (isSyncing)
            const TacticalHUD(label: "Syncing with grid..."),
        ],
      ),
    );
  }

  Widget _buildImagePickerSection() {
    return GestureDetector(
      onTap: _pickImage,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            height: 220, width: double.infinity,
            decoration: BoxDecoration(
              color: const Color(0xFF161B22),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.white10),
            ),
            child: _image == null
                ? const Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.add_a_photo_rounded, color: Colors.orangeAccent, size: 40),
                SizedBox(height: 12),
                Text("CAPTURE EVIDENCE", style: TextStyle(color: Colors.white38, fontSize: 10, letterSpacing: 1)),
              ],
            )
                : ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: kIsWeb
                  ? Image.network(_image!.path, fit: BoxFit.cover)
                  : Image.file(File(_image!.path), fit: BoxFit.cover),
            ),
          ),
          if (_image != null)
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _scanController,
                builder: (context, child) => CustomPaint(
                  painter: _ScannerEffectPainter(progress: _scanController.value),
                ),
              ),
            ),
          FadeTransition(
            opacity: _holoOpacity,
            child: ScaleTransition(
              scale: _holoScale,
              child: Icon(_categoryIcons[_selectedCategory], color: Colors.orangeAccent, size: 80),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryChips() {
    return Wrap(
      spacing: 10,
      children: _categories.map((cat) {
        final isSelected = _selectedCategory == cat;
        return ChoiceChip(
          label: Text(cat),
          selected: isSelected,
          onSelected: (val) => _onCategorySelected(cat),
        );
      }).toList(),
    );
  }

  Widget _buildTextField(TextEditingController controller, String hint, {int maxLines = 1}) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      decoration: InputDecoration(hintText: hint),
    );
  }

  Widget _buildSubmitButton(bool loading) {
    return SizedBox(
      width: double.infinity,
      height: 55,
      child: ElevatedButton(
        onPressed: loading ? null : _handleSubmission,
        child: const Text("Submit"),
      ),
    );
  }

  Widget _buildLabel(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(text, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white38, fontSize: 10, letterSpacing: 1)),
  );
}

// --- PAINTER ---

class _ScannerEffectPainter extends CustomPainter {
  final double progress;
  _ScannerEffectPainter({required this.progress});
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.orangeAccent.withOpacity(0.4)..strokeWidth = 2.0..style = PaintingStyle.stroke;
    double l = 15.0;
    canvas.drawPath(Path()..moveTo(10, 10 + l)..lineTo(10, 10)..lineTo(10 + l, 10), paint);
    canvas.drawPath(Path()..moveTo(size.width - 10 - l, 10)..lineTo(size.width - 10, 10)..lineTo(size.width - 10, 10 + l), paint);
    canvas.drawPath(Path()..moveTo(10, size.height - 10 - l)..lineTo(10, size.height - 10)..lineTo(10 + l, size.height - 10), paint);
    canvas.drawPath(Path()..moveTo(size.width - 10 - l, size.height - 10)..lineTo(size.width - 10, size.height - 10)..lineTo(size.width - 10, size.height - 10 - l), paint);
    double y = 10 + (progress * (size.height - 20));
    canvas.drawLine(Offset(10, y), Offset(size.width - 10, y), paint..strokeWidth = 2);
  }
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}