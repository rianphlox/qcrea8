import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/project_provider.dart';
import '../models/clip.dart';

class TrimScreen extends StatefulWidget {
  final String clipId;

  const TrimScreen({super.key, required this.clipId});

  @override
  State<TrimScreen> createState() => _TrimScreenState();
}

class _TrimScreenState extends State<TrimScreen> {
  VideoClip? _clip;
  double _trimStart = 0.0;
  double _trimEnd = 0.0;
  double _currentPosition = 0.0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadClip();
    });
  }

  void _loadClip() {
    final projectProvider = context.read<ProjectProvider>();
    final project = projectProvider.currentProject;

    if (project != null) {
      final clip = project.clips.firstWhere((c) => c.id == widget.clipId);
      setState(() {
        _clip = clip;
        _trimStart = clip.trimStart;
        _trimEnd = clip.trimEnd;
        _currentPosition = clip.trimStart;
      });
    }
  }

  void _updateTrimStart(double value) {
    setState(() {
      _trimStart = value.clamp(0.0, _trimEnd - 0.1);
      if (_currentPosition < _trimStart) {
        _currentPosition = _trimStart;
      }
    });
  }

  void _updateTrimEnd(double value) {
    setState(() {
      _trimEnd = value.clamp(_trimStart + 0.1, _clip?.duration ?? 0.0);
      if (_currentPosition > _trimEnd) {
        _currentPosition = _trimEnd;
      }
    });
  }

  void _applyTrim() {
    if (_clip != null) {
      final projectProvider = context.read<ProjectProvider>();
      projectProvider.trimClip(widget.clipId, _trimStart, _trimEnd);
      Navigator.pop(context);
    }
  }

  void _splitClip() {
    if (_clip != null) {
      final splitTime = _currentPosition - _trimStart;
      final projectProvider = context.read<ProjectProvider>();
      projectProvider.splitClip(widget.clipId, splitTime);
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_clip == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Trim Clip')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final effectiveDuration = _trimEnd - _trimStart;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Trim Clip'),
        actions: [
          TextButton(
            onPressed: _applyTrim,
            child: const Text('Apply'),
          ),
        ],
      ),
      body: Column(
        children: [
          // Video preview area
          Expanded(
            flex: 3,
            child: Container(
              color: Colors.black,
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.play_circle_outline,
                      size: 80,
                      color: Colors.white.withValues(alpha: 0.7),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Video Preview',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Trim controls
          Expanded(
            flex: 2,
            child: Container(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Trim Controls',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),

                  // Timeline visualization
                  _buildTimelineVisualization(),

                  const SizedBox(height: 24),

                  // Trim start control
                  Row(
                    children: [
                      const Icon(Icons.schedule, size: 20),
                      const SizedBox(width: 8),
                      const Text('Start:'),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Slider(
                          value: _trimStart,
                          max: _clip!.duration,
                          onChanged: _updateTrimStart,
                          label: _formatDuration(_trimStart),
                        ),
                      ),
                      SizedBox(
                        width: 60,
                        child: Text(
                          _formatDuration(_trimStart),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),

                  // Trim end control
                  Row(
                    children: [
                      const Icon(Icons.schedule, size: 20),
                      const SizedBox(width: 8),
                      const Text('End:'),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Slider(
                          value: _trimEnd,
                          max: _clip!.duration,
                          onChanged: _updateTrimEnd,
                          label: _formatDuration(_trimEnd),
                        ),
                      ),
                      SizedBox(
                        width: 60,
                        child: Text(
                          _formatDuration(_trimEnd),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Duration info
                  Row(
                    children: [
                      const Icon(Icons.timer, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'Duration: ${_formatDuration(effectiveDuration)}',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ],
                  ),

                  const Spacer(),

                  // Action buttons
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _splitClip,
                          icon: const Icon(Icons.content_cut),
                          label: const Text('Split at Current'),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _applyTrim,
                          icon: const Icon(Icons.check),
                          label: const Text('Apply Trim'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimelineVisualization() {
    return Container(
      height: 60,
      decoration: BoxDecoration(
        border: Border.all(color: Colors.white24),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Stack(
        children: [
          // Full duration background
          Container(
            decoration: BoxDecoration(
              color: Colors.white10,
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          // Active section
          Positioned(
            left: (_trimStart / _clip!.duration) * 300,
            width: ((_trimEnd - _trimStart) / _clip!.duration) * 300,
            top: 0,
            bottom: 0,
            child: Container(
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.3),
                border: Border.all(
                  color: Theme.of(context).colorScheme.primary,
                  width: 2,
                ),
                borderRadius: BorderRadius.circular(6),
              ),
            ),
          ),
          // Current position indicator
          Positioned(
            left: (_currentPosition / _clip!.duration) * 300 - 1,
            top: 0,
            bottom: 0,
            child: Container(
              width: 2,
              color: Colors.red,
            ),
          ),
          // Time markers
          Positioned.fill(
            child: GestureDetector(
              onTapDown: (details) {
                final position = (details.localPosition.dx / 300) * _clip!.duration;
                setState(() {
                  _currentPosition = position.clamp(_trimStart, _trimEnd);
                });
              },
            ),
          ),
        ],
      ),
    );
  }

  String _formatDuration(double seconds) {
    final duration = Duration(seconds: seconds.round());
    final minutes = duration.inMinutes;
    final remainingSeconds = duration.inSeconds % 60;
    return '${minutes}:${remainingSeconds.toString().padLeft(2, '0')}';
  }
}