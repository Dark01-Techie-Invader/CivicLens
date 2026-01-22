import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

class VideoBackground extends StatefulWidget {
  final Widget child;
  final String videoPath;

  const VideoBackground({super.key, required this.child, required this.videoPath});

  @override
  State<VideoBackground> createState() => _VideoBackgroundState();
}

class _VideoBackgroundState extends State<VideoBackground> {
  late VideoPlayerController _controller;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.asset(widget.videoPath)
      ..initialize().then((_) {
        _controller.setLooping(true);
        _controller.setVolume(0); // Mute for login screen
        _controller.play();
        setState(() {}); // Show video once ready
      });
  }

  @override
  void dispose() {
    _controller.dispose(); // Important: Frees up memory
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // 1. The Video
        _controller.value.isInitialized
            ? SizedBox.expand(
          child: FittedBox(
            fit: BoxFit.cover,
            child: SizedBox(
              width: _controller.value.size.width,
              height: _controller.value.size.height,
              child: VideoPlayer(_controller),
            ),
          ),
        )
            : Container(color: const Color(0xFF0A0E14)), // Black fallback

        // 2. The Dark Overlay (Makes text readable)
        Container(color: Colors.black.withOpacity(0.5)),

        // 3. The Actual Screen Content
        widget.child,
      ],
    );
  }
}