import 'dart:io';
import 'package:flutter/material.dart';

class TacticalImagePreview extends StatelessWidget {
  final File? imageFile;
  final VoidCallback onClear;

  const TacticalImagePreview({
    super.key,
    required this.imageFile,
    required this.onClear
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 250,
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFF161B22),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.orangeAccent.withOpacity(0.2)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          children: [
            if (imageFile != null)
            // THE ACTUAL IMAGE
              Positioned.fill(
                child: Image.file(imageFile!, fit: BoxFit.cover),
              )
            else
            // EMPTY STATE
              const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.camera_enhance_outlined, color: Colors.white10, size: 50),
                    SizedBox(height: 10),
                    Text("AWAITING_VISUAL_INPUT",
                        style: TextStyle(color: Colors.white10, letterSpacing: 2, fontSize: 10)),
                  ],
                ),
              ),

            // --- TACTICAL OVERLAYS (Only visible when image exists) ---
            if (imageFile != null) ...[
              // Digital Scan Lines
              Opacity(
                opacity: 0.1,
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.transparent, Colors.black, Colors.transparent],
                      stops: [0.0, 0.5, 1.0],
                    ),
                  ),
                ),
              ),

              // Corner Brackets
              _buildCorner(tl: true), _buildCorner(tr: true),
              _buildCorner(bl: true), _buildCorner(br: true),

              // Metadata Label
              Positioned(
                bottom: 15,
                left: 15,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  color: Colors.black54,
                  child: const Text(
                    "IMG_VERIFIED // SECURE_UPLINK",
                    style: TextStyle(color: Colors.orangeAccent, fontSize: 8, fontWeight: FontWeight.bold, letterSpacing: 1),
                  ),
                ),
              ),

              // Delete/Clear Button
              Positioned(
                top: 10,
                right: 10,
                child: IconButton(
                  onPressed: onClear,
                  icon: const Icon(Icons.cancel_rounded, color: Colors.redAccent),
                  style: IconButton.styleFrom(backgroundColor: Colors.black54),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCorner({bool tl = false, bool tr = false, bool bl = false, bool br = false}) {
    return Positioned(
      top: (tl || tr) ? 15 : null,
      bottom: (bl || br) ? 15 : null,
      left: (tl || bl) ? 15 : null,
      right: (tr || br) ? 15 : null,
      child: Container(
        width: 15,
        height: 15,
        decoration: BoxDecoration(
          border: Border(
            top: (tl || tr) ? const BorderSide(color: Colors.orangeAccent, width: 2) : BorderSide.none,
            bottom: (bl || br) ? const BorderSide(color: Colors.orangeAccent, width: 2) : BorderSide.none,
            left: (tl || bl) ? const BorderSide(color: Colors.orangeAccent, width: 2) : BorderSide.none,
            right: (tr || br) ? const BorderSide(color: Colors.orangeAccent, width: 2) : BorderSide.none,
          ),
        ),
      ),
    );
  }
}