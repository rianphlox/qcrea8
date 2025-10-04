import 'dart:io';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import '../models/clip.dart';

class VideoPlayerWidget extends StatefulWidget {
  final List<VideoClip> clips;
  final double currentPosition;
  final Function(double) onPositionChanged;

  const VideoPlayerWidget({
    super.key,
    required this.clips,
    required this.currentPosition,
    required this.onPositionChanged,
  });

  @override
  State<VideoPlayerWidget> createState() => _VideoPlayerWidgetState();
}

class _VideoPlayerWidgetState extends State<VideoPlayerWidget> {
  VideoPlayerController? _controller;
  bool _isPlaying = false;
  bool _isInitialized = false;
  bool _isSeeking = false;
  VoidCallback? _listener;

  @override
  void initState() {
    super.initState();
    _initializePlayer();
  }

  @override
  void didUpdateWidget(VideoPlayerWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.clips != widget.clips) {
      _initializePlayer();
    }
    if (oldWidget.currentPosition != widget.currentPosition) {
      _seekToPosition(widget.currentPosition);
    }
  }

  @override
  void dispose() {
    // Remove listener before disposing controller
    if (_listener != null && _controller != null) {
      _controller!.removeListener(_listener!);
      _listener = null;
    }
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _initializePlayer() async {
    // Remove existing listener
    if (_listener != null && _controller != null) {
      _controller!.removeListener(_listener!);
      _listener = null;
    }

    await _controller?.dispose();

    if (widget.clips.isEmpty) {
      setState(() {
        _controller = null;
        _isInitialized = false;
      });
      return;
    }

    // Calculate total duration
    // Note: Total duration calculation would be used for timeline positioning

    // For now, just play the first clip
    // In a full implementation, you'd need to handle switching between clips
    final firstClip = widget.clips.first;

    try {
      _controller = VideoPlayerController.file(
        File(firstClip.filePath),
      );

      await _controller!.initialize();

      if (mounted) {
        setState(() {
          _isInitialized = true;
          // Current clip tracking would be used for multi-clip support
        });
      }

      // Create and store the listener
      _listener = () {
        if (mounted && !_isSeeking) {
          final isPlaying = _controller!.value.isPlaying;
          if (isPlaying != _isPlaying && mounted) {
            setState(() {
              _isPlaying = isPlaying;
            });
          }

          // Update position only if there's a significant difference to avoid loops
          final position = _controller!.value.position.inMilliseconds / 1000.0;
          final difference = (position - widget.currentPosition).abs();
          if (difference > 0.1) { // Only update if difference is more than 0.1 seconds
            widget.onPositionChanged(position);
          }
        }
      };

      _controller!.addListener(_listener!);
    } catch (e) {
      debugPrint('Error initializing video player: $e');
      if (mounted) {
        setState(() {
          _isInitialized = false;
        });
      }
    }
  }

  void _seekToPosition(double position) {
    if (_controller != null && _isInitialized) {
      _isSeeking = true;
      final duration = Duration(milliseconds: (position * 1000).round());
      _controller!.seekTo(duration).then((_) {
        // Add a small delay before allowing listener updates again
        Future.delayed(const Duration(milliseconds: 100), () {
          if (mounted) {
            _isSeeking = false;
          }
        });
      });
    }
  }

  void _togglePlayPause() {
    if (_controller != null && _isInitialized) {
      if (_isPlaying) {
        _controller!.pause();
      } else {
        _controller!.play();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.clips.isEmpty) {
      return const Center(
        child: Text(
          'No clips to preview',
          style: TextStyle(color: Colors.white70),
        ),
      );
    }

    if (!_isInitialized) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    return Stack(
      alignment: Alignment.center,
      children: [
        // Video player
        Center(
          child: AspectRatio(
            aspectRatio: _controller!.value.aspectRatio,
            child: VideoPlayer(_controller!),
          ),
        ),
        // Play/pause button overlay
        GestureDetector(
          onTap: _togglePlayPause,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.3),
              shape: BoxShape.circle,
            ),
            child: Icon(
              _isPlaying ? Icons.pause : Icons.play_arrow,
              size: 64,
              color: Colors.white,
            ),
          ),
        ),
        // Video controls overlay
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: _buildVideoControls(),
        ),
      ],
    );
  }

  Widget _buildVideoControls() {
    if (_controller == null) return const SizedBox.shrink();

    final position = _controller!.value.position;
    final duration = _controller!.value.duration;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.transparent,
            Colors.black.withValues(alpha: 0.7),
          ],
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Progress slider
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 2,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
            ),
            child: Slider(
              value: position.inMilliseconds.toDouble(),
              max: duration.inMilliseconds.toDouble(),
              onChanged: (value) {
                final newPosition = Duration(milliseconds: value.round());
                _isSeeking = true;
                _controller!.seekTo(newPosition).then((_) {
                  Future.delayed(const Duration(milliseconds: 100), () {
                    if (mounted) {
                      _isSeeking = false;
                    }
                  });
                });
                widget.onPositionChanged(newPosition.inMilliseconds / 1000.0);
              },
            ),
          ),
          // Time display and controls
          Row(
            children: [
              Text(
                _formatDuration(position),
                style: const TextStyle(color: Colors.white, fontSize: 12),
              ),
              const Spacer(),
              IconButton(
                onPressed: _togglePlayPause,
                icon: Icon(
                  _isPlaying ? Icons.pause : Icons.play_arrow,
                  color: Colors.white,
                ),
              ),
              const Spacer(),
              Text(
                _formatDuration(duration),
                style: const TextStyle(color: Colors.white, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);

    if (hours > 0) {
      return '${twoDigits(hours)}:${twoDigits(minutes)}:${twoDigits(seconds)}';
    } else {
      return '${twoDigits(minutes)}:${twoDigits(seconds)}';
    }
  }
}