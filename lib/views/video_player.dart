import 'dart:async';

import 'package:carb_cruncher/models/rss/video_item.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';

class VideoPlayerPage extends StatefulWidget {
  final VideoItem video;
  const VideoPlayerPage({super.key, required this.video});

  @override
  State<VideoPlayerPage> createState() => _VideoPlayerPageState();
}

class _VideoPlayerPageState extends State<VideoPlayerPage> {
  VideoPlayerController? _controller;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final uri = Uri.tryParse(widget.video.directVideoUrl);
    if (uri == null || widget.video.videoUrl.isEmpty) {
      setState(() => _error = 'This video has no playable file.');
      return;
    }

    final controller = VideoPlayerController.networkUrl(uri);
    try {
      await controller.initialize().timeout(const Duration(seconds: 30));
      if (!mounted) {
        controller.dispose();
        return;
      }
      controller.addListener(_onPlayerChanged);
      setState(() => _controller = controller);
      await controller.play();
    } catch (e) {
      debugPrint('Video failed to load: $e');
      controller.dispose();
      if (mounted) {
        setState(
          () => _error = e is TimeoutException
              ? 'The video took too long to load.'
              : 'Could not play this video.\n$e',
        );
      }
    }
  }

  void _onPlayerChanged() {
    final value = _controller?.value;
    if (value != null && value.hasError && _error == null) {
      debugPrint('Video playback error: ${value.errorDescription}');
      setState(() => _error = 'Playback error: ${value.errorDescription}');
    } else if (mounted) {
      setState(() {}); // refresh play/pause icon
    }
  }

  @override
  void dispose() {
    _controller?.removeListener(_onPlayerChanged);
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _openInBrowser() async {
    final uri = Uri.tryParse(widget.video.link);
    if (uri != null) await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(title: Text(widget.video.title, maxLines: 1)),
      body: Center(
        child: _error != null
            ? Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: _openInBrowser,
                      icon: const Icon(Icons.open_in_new),
                      label: const Text('Open in browser'),
                    ),
                  ],
                ),
              )
            : controller == null
            ? const CircularProgressIndicator()
            : AspectRatio(
                aspectRatio: controller.value.aspectRatio,
                child: Stack(
                  alignment: Alignment.bottomCenter,
                  children: [
                    GestureDetector(
                      onTap: () => controller.value.isPlaying
                          ? controller.pause()
                          : controller.play(),
                      child: VideoPlayer(controller),
                    ),
                    if (!controller.value.isPlaying)
                      const Center(
                        child: Icon(
                          Icons.play_circle_fill,
                          size: 72,
                          color: Colors.white70,
                        ),
                      ),
                    VideoProgressIndicator(controller, allowScrubbing: true),
                  ],
                ),
              ),
      ),
    );
  }
}
