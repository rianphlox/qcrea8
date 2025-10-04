import 'dart:io';
import 'package:flutter/material.dart';
import 'package:reorderables/reorderables.dart';
import '../models/clip.dart';

/// Timeline widget displaying video clips with drag-and-drop reordering
class TimelineWidget extends StatefulWidget {
  final List<VideoClip> clips;
  final double currentPosition;
  final String? selectedClipId;
  final Function(String?) onClipSelected;
  final Function(double) onPositionChanged;
  final Function(int oldIndex, int newIndex) onClipReordered;

  const TimelineWidget({
    super.key,
    required this.clips,
    required this.currentPosition,
    this.selectedClipId,
    required this.onClipSelected,
    required this.onPositionChanged,
    required this.onClipReordered,
  });

  @override
  State<TimelineWidget> createState() => _TimelineWidgetState();
}

class _TimelineWidgetState extends State<TimelineWidget> {
  final ScrollController _backgroundScrollController = ScrollController();
  double _pixelsPerSecond = 10.0; // Zoom level
  bool _isDragging = false;

  @override
  void dispose() {
    _backgroundScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.clips.isEmpty) {
      return _buildEmptyTimeline();
    }

    final totalDuration = widget.clips.fold<double>(
      0.0,
      (sum, clip) => sum + clip.effectiveDuration,
    );

    return Container(
      color: Theme.of(context).colorScheme.surface,
      child: Column(
        children: [
          _buildTimelineHeader(),
          Expanded(
            child: _buildTimelineContent(totalDuration),
          ),
          _buildTimelineControls(),
        ],
      ),
    );
  }

  Widget _buildEmptyTimeline() {
    return Container(
      color: Theme.of(context).colorScheme.surface,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.video_settings_outlined,
              size: 48,
              color: Colors.white.withValues(alpha: 0.3),
            ),
            const SizedBox(height: 8),
            Text(
              'Timeline Empty',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Colors.white54,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Import videos to see them here',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.white38,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimelineHeader() {
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        border: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.3),
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.video_library,
            size: 20,
            color: Colors.white70,
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              'Timeline',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: Colors.white70,
                fontWeight: FontWeight.w500,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          _buildZoomControls(),
        ],
      ),
    );
  }

  Widget _buildZoomControls() {
    return Flexible(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: const Icon(Icons.zoom_out, size: 18),
            onPressed: _zoomOut,
            color: Colors.white70,
            iconSize: 18,
            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
            padding: const EdgeInsets.all(2),
          ),
          Flexible(
            child: Text(
              '${(_pixelsPerSecond * 10).round()}%',
              style: const TextStyle(color: Colors.white70, fontSize: 11),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.zoom_in, size: 18),
            onPressed: _zoomIn,
            color: Colors.white70,
            iconSize: 18,
            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
            padding: const EdgeInsets.all(2),
          ),
        ],
      ),
    );
  }

  Widget _buildTimelineContent(double totalDuration) {
    return Stack(
      children: [
        _buildTimelineBackground(totalDuration),
        _buildClipTrack(),
        _buildPlayhead(),
      ],
    );
  }

  Widget _buildTimelineBackground(double totalDuration) {
    final timelineWidth = totalDuration * _pixelsPerSecond;

    return GestureDetector(
      onTapDown: (details) => _handleTimelineTap(details, totalDuration),
      onPanStart: (_) => _isDragging = true,
      onPanUpdate: (details) => _handleTimelineDrag(details, totalDuration),
      onPanEnd: (_) => _isDragging = false,
      child: SingleChildScrollView(
        controller: _backgroundScrollController,
        scrollDirection: Axis.horizontal,
        child: Container(
          width: timelineWidth.clamp(MediaQuery.of(context).size.width, double.infinity),
          height: double.infinity,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.5),
            border: Border.all(
              color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.3),
            ),
          ),
          child: _buildTimelineRuler(totalDuration),
        ),
      ),
    );
  }

  Widget _buildTimelineRuler(double totalDuration) {
    return CustomPaint(
      painter: TimelineRulerPainter(
        totalDuration: totalDuration,
        pixelsPerSecond: _pixelsPerSecond,
        textStyle: Theme.of(context).textTheme.bodySmall!,
      ),
      child: Container(),
    );
  }

  Widget _buildClipTrack() {
    return Positioned(
      top: 30, // Below the ruler
      left: 0,
      right: 0,
      bottom: 0,
      child: SizedBox(
        height: 80,
        child: ReorderableRow(
          onReorder: (oldIndex, newIndex) {
            widget.onClipReordered(oldIndex, newIndex);
          },
          children: _buildClipWidgets(),
        ),
      ),
    );
  }

  List<Widget> _buildClipWidgets() {
    return widget.clips.map((clip) {
      return _ClipTileWidget(
        key: ValueKey(clip.id),
        clip: clip,
        pixelsPerSecond: _pixelsPerSecond,
        isSelected: widget.selectedClipId == clip.id,
        onTap: () => widget.onClipSelected(clip.id),
      );
    }).toList();
  }

  Widget _buildPlayhead() {
    final playheadPosition = _getPlayheadPosition();

    return Positioned(
      left: playheadPosition,
      top: 0,
      bottom: 0,
      child: Container(
        width: 2,
        color: Theme.of(context).colorScheme.primary,
        child: Column(
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary,
                shape: BoxShape.circle,
              ),
            ),
            Expanded(
              child: Container(
                width: 2,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimelineControls() {
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        border: Border(
          top: BorderSide(
            color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.3),
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          Flexible(
            child: Text(
              _formatDuration(widget.currentPosition),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Colors.white70,
                fontFamily: 'monospace',
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const Text(' / ', style: TextStyle(color: Colors.white54, fontSize: 12)),
          Flexible(
            child: Text(
              _formatDuration(_getTotalDuration()),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Colors.white54,
                fontFamily: 'monospace',
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          if (widget.clips.isNotEmpty)
            Flexible(
              child: Text(
                '${widget.clips.length} clip${widget.clips.length == 1 ? '' : 's'}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.white54,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
      ),
    );
  }

  void _handleTimelineTap(TapDownDetails details, double totalDuration) {
    final RenderBox box = context.findRenderObject() as RenderBox;
    final localPosition = box.globalToLocal(details.globalPosition);
    final scrollOffset = _backgroundScrollController.hasClients ? _backgroundScrollController.offset : 0.0;
    final timelinePosition = localPosition.dx + scrollOffset;

    final newPosition = (timelinePosition / _pixelsPerSecond).clamp(0.0, totalDuration);
    widget.onPositionChanged(newPosition);
  }

  void _handleTimelineDrag(DragUpdateDetails details, double totalDuration) {
    if (!_isDragging) return;

    final scrollOffset = _backgroundScrollController.hasClients ? _backgroundScrollController.offset : 0.0;
    final timelinePosition = details.localPosition.dx + scrollOffset;
    final newPosition = (timelinePosition / _pixelsPerSecond).clamp(0.0, totalDuration);

    widget.onPositionChanged(newPosition);
  }

  double _getPlayheadPosition() {
    double position = 0.0;
    double currentTime = 0.0;

    for (final clip in widget.clips) {
      if (currentTime + clip.effectiveDuration >= widget.currentPosition) {
        position += (widget.currentPosition - currentTime) * _pixelsPerSecond;
        break;
      }
      currentTime += clip.effectiveDuration;
      position += clip.effectiveDuration * _pixelsPerSecond;
    }

    // Check if ScrollController is attached before accessing offset
    final scrollOffset = _backgroundScrollController.hasClients ? _backgroundScrollController.offset : 0.0;
    return position - scrollOffset;
  }

  double _getTotalDuration() {
    return widget.clips.fold<double>(
      0.0,
      (sum, clip) => sum + clip.effectiveDuration,
    );
  }

  void _zoomIn() {
    setState(() {
      _pixelsPerSecond = (_pixelsPerSecond * 1.5).clamp(5.0, 100.0);
    });
  }

  void _zoomOut() {
    setState(() {
      _pixelsPerSecond = (_pixelsPerSecond / 1.5).clamp(5.0, 100.0);
    });
  }

  String _formatDuration(double seconds) {
    final duration = Duration(milliseconds: (seconds * 1000).round());
    final minutes = duration.inMinutes;
    final secs = duration.inSeconds % 60;
    final ms = duration.inMilliseconds % 1000 ~/ 10;
    return '${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}.${ms.toString().padLeft(2, '0')}';
  }
}

/// Individual clip tile widget
class _ClipTileWidget extends StatelessWidget {
  final VideoClip clip;
  final double pixelsPerSecond;
  final bool isSelected;
  final VoidCallback onTap;

  const _ClipTileWidget({
    super.key,
    required this.clip,
    required this.pixelsPerSecond,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final width = clip.effectiveDuration * pixelsPerSecond;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: width.clamp(60.0, double.infinity),
        height: 80,
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: isSelected
              ? Theme.of(context).colorScheme.primary
              : Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(8),
          border: isSelected
              ? Border.all(
                  color: Theme.of(context).colorScheme.primary,
                  width: 2,
                )
              : Border.all(
                  color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.3),
                ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.3),
                    blurRadius: 8,
                    spreadRadius: 2,
                  ),
                ]
              : null,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: Stack(
            children: [
              // Thumbnail background
              _buildThumbnail(),

              // Clip info overlay
              Positioned(
                bottom: 4,
                left: 4,
                right: 4,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    _formatDuration(clip.effectiveDuration),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),

              // Trim indicators
              if (clip.trimStart > 0 || clip.trimEnd < clip.duration)
                _buildTrimIndicators(),

              // Speed indicator
              if (clip.speed != 1.0)
                Positioned(
                  top: 4,
                  right: 4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.orange.withValues(alpha: 0.8),
                      borderRadius: BorderRadius.circular(3),
                    ),
                    child: Text(
                      '${clip.speed}x',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 8,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),

              // Filter indicator
              if (clip.filters.isNotEmpty)
                Positioned(
                  top: 4,
                  left: 4,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: Colors.purple.withValues(alpha: 0.8),
                      borderRadius: BorderRadius.circular(3),
                    ),
                    child: const Icon(
                      Icons.filter_vintage,
                      color: Colors.white,
                      size: 12,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildThumbnail() {
    if (clip.thumbnailPath.isNotEmpty && File(clip.thumbnailPath).existsSync()) {
      return Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          image: DecorationImage(
            image: FileImage(File(clip.thumbnailPath)),
            fit: BoxFit.cover,
          ),
        ),
      );
    }

    return Container(
      width: double.infinity,
      height: double.infinity,
      color: Colors.grey.shade800,
      child: const Center(
        child: Icon(
          Icons.video_library,
          color: Colors.white54,
          size: 24,
        ),
      ),
    );
  }

  Widget _buildTrimIndicators() {
    return Stack(
      children: [
        if (clip.trimStart > 0)
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            child: Container(
              width: 3,
              color: Colors.yellow,
            ),
          ),
        if (clip.trimEnd < clip.duration)
          Positioned(
            right: 0,
            top: 0,
            bottom: 0,
            child: Container(
              width: 3,
              color: Colors.yellow,
            ),
          ),
      ],
    );
  }

  String _formatDuration(double seconds) {
    final duration = Duration(milliseconds: (seconds * 1000).round());
    final minutes = duration.inMinutes;
    final secs = duration.inSeconds % 60;
    return '$minutes:${secs.toString().padLeft(2, '0')}';
  }
}

/// Custom painter for timeline ruler
class TimelineRulerPainter extends CustomPainter {
  final double totalDuration;
  final double pixelsPerSecond;
  final TextStyle textStyle;

  TimelineRulerPainter({
    required this.totalDuration,
    required this.pixelsPerSecond,
    required this.textStyle,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white54
      ..strokeWidth = 1;

    final textPainter = TextPainter(
      textDirection: TextDirection.ltr,
    );

    // Draw major tick marks every 10 seconds
    for (double second = 0; second <= totalDuration; second += 10) {
      final x = second * pixelsPerSecond;

      canvas.drawLine(
        Offset(x, size.height - 20),
        Offset(x, size.height),
        paint,
      );

      // Draw time labels
      textPainter.text = TextSpan(
        text: _formatTime(second),
        style: textStyle.copyWith(color: Colors.white54, fontSize: 10),
      );
      textPainter.layout();

      textPainter.paint(
        canvas,
        Offset(x - textPainter.width / 2, size.height - 18),
      );
    }

    // Draw minor tick marks every 1 second
    paint.strokeWidth = 0.5;
    paint.color = Colors.white30;

    for (double second = 0; second <= totalDuration; second += 1) {
      if (second % 10 != 0) {
        final x = second * pixelsPerSecond;
        canvas.drawLine(
          Offset(x, size.height - 10),
          Offset(x, size.height),
          paint,
        );
      }
    }
  }

  String _formatTime(double seconds) {
    final duration = Duration(seconds: seconds.round());
    final minutes = duration.inMinutes;
    final secs = duration.inSeconds % 60;
    return '$minutes:${secs.toString().padLeft(2, '0')}';
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}