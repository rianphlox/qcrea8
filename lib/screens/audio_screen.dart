import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import '../providers/project_provider.dart';
import '../models/clip.dart';

class AudioScreen extends StatefulWidget {
  const AudioScreen({super.key});

  @override
  State<AudioScreen> createState() => _AudioScreenState();
}

class _AudioScreenState extends State<AudioScreen> {
  @override
  Widget build(BuildContext context) {
    return Consumer<ProjectProvider>(
      builder: (context, projectProvider, child) {
        final project = projectProvider.currentProject;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Audio Editor'),
            actions: [
              IconButton(
                icon: const Icon(Icons.add),
                onPressed: _addAudioTrack,
                tooltip: 'Add Audio Track',
              ),
            ],
          ),
          body: project == null
              ? const Center(child: Text('No project loaded'))
              : _buildAudioEditor(project.clips),
        );
      },
    );
  }

  Widget _buildAudioEditor(List<VideoClip> clips) {
    return Column(
      children: [
        // Global audio controls
        _buildGlobalAudioControls(),
        const Divider(),

        // Clip audio controls
        Expanded(
          child: ListView.builder(
            itemCount: clips.length,
            itemBuilder: (context, index) {
              return _buildClipAudioControls(clips[index]);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildGlobalAudioControls() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Global Audio',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _addBackgroundMusic,
            icon: const Icon(Icons.library_music),
            label: const Text('Add Background Music'),
          ),
        ],
      ),
    );
  }

  Widget _buildClipAudioControls(VideoClip clip) {
    return Card(
      margin: const EdgeInsets.all(8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.video_library,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Clip ${clip.id.substring(0, 8)}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Switch(
                  value: !clip.muteOriginalAudio,
                  onChanged: (value) {
                    context.read<ProjectProvider>().muteClipAudio(clip.id, !value);
                  },
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Audio tracks
            if (clip.audioTracks.isNotEmpty) ...[
              const Text('Audio Tracks:'),
              const SizedBox(height: 8),
              ...clip.audioTracks.map((track) => _buildAudioTrackItem(clip.id, track)),
            ],

            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => _addAudioToClip(clip.id),
              icon: const Icon(Icons.add),
              label: const Text('Add Audio Track'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAudioTrackItem(String clipId, AudioTrack track) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.white24),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.audiotrack, size: 16),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  track.filePath.split('/').last,
                  style: Theme.of(context).textTheme.bodyMedium,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.delete, color: Colors.red),
                onPressed: () {
                  context.read<ProjectProvider>().removeAudioTrackFromClip(clipId, track.id);
                },
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Volume control
          Row(
            children: [
              const Icon(Icons.volume_up, size: 16),
              const SizedBox(width: 8),
              Expanded(
                child: Slider(
                  value: track.volume,
                  onChanged: (value) {
                    final updatedTrack = track.copyWith(volume: value);
                    _updateAudioTrack(clipId, track.id, updatedTrack);
                  },
                  label: '${(track.volume * 100).round()}%',
                ),
              ),
              Text('${(track.volume * 100).round()}%'),
            ],
          ),

          // Fade controls
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Fade In', style: TextStyle(fontSize: 12)),
                    Slider(
                      value: track.fadeInDuration,
                      max: 5.0,
                      onChanged: (value) {
                        final updatedTrack = track.copyWith(fadeInDuration: value);
                        _updateAudioTrack(clipId, track.id, updatedTrack);
                      },
                      label: '${track.fadeInDuration.toStringAsFixed(1)}s',
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Fade Out', style: TextStyle(fontSize: 12)),
                    Slider(
                      value: track.fadeOutDuration,
                      max: 5.0,
                      onChanged: (value) {
                        final updatedTrack = track.copyWith(fadeOutDuration: value);
                        _updateAudioTrack(clipId, track.id, updatedTrack);
                      },
                      label: '${track.fadeOutDuration.toStringAsFixed(1)}s',
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _addAudioTrack() async {
    await _pickAudioFile((filePath) {
      final provider = context.read<ProjectProvider>();
      final project = provider.currentProject;

      if (project != null && project.clips.isNotEmpty) {
        // Add audio track to the first clip as a demonstration
        // In a full implementation, this would add to a global audio layer
        final firstClip = project.clips.first;
        // Create new audio track
        final audioTrack = AudioTrack(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          filePath: filePath,
          volume: 0.5, // 50% volume mix
          startOffset: 0.0,
          duration: firstClip.duration,
        );

        final updatedClip = firstClip.copyWith(
          audioTracks: [...firstClip.audioTracks, audioTrack],
        );
        provider.updateClip(updatedClip);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Audio track added to first clip: ${filePath.split('/').last}')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Add video clips first before adding audio')),
        );
      }
    });
  }

  Future<void> _addBackgroundMusic() async {
    await _pickAudioFile((filePath) {
      final provider = context.read<ProjectProvider>();
      final project = provider.currentProject;

      if (project != null && project.clips.isNotEmpty) {
        // Add background music to all clips
        for (final clip in project.clips) {
          final audioTrack = AudioTrack(
            id: DateTime.now().millisecondsSinceEpoch.toString(),
            filePath: filePath,
            volume: 0.3, // 30% volume for background
            startOffset: 0.0,
            duration: clip.duration,
          );

          final updatedClip = clip.copyWith(
            audioTracks: [...clip.audioTracks, audioTrack],
          );
          provider.updateClip(updatedClip);
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Background music added to all clips: ${filePath.split('/').last}')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Add video clips first before adding background music')),
        );
      }
    });
  }

  Future<void> _addAudioToClip(String clipId) async {
    await _pickAudioFile((filePath) {
      final audioTrack = AudioTrack(
        filePath: filePath,
        duration: 30.0, // Would need to get actual duration
        volume: 0.5,
      );
      context.read<ProjectProvider>().addAudioTrackToClip(clipId, audioTrack);
    });
  }

  Future<void> _pickAudioFile(Function(String) onFilePicked) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.audio,
        allowMultiple: false,
      );

      if (result != null && result.files.single.path != null) {
        onFilePicked(result.files.single.path!);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error picking audio file: $e')),
        );
      }
    }
  }

  void _updateAudioTrack(String clipId, String trackId, AudioTrack updatedTrack) {
    final projectProvider = context.read<ProjectProvider>();
    final project = projectProvider.currentProject;

    if (project != null) {
      final clip = project.clips.firstWhere((c) => c.id == clipId);
      final updatedTracks = clip.audioTracks.map((track) {
        return track.id == trackId ? updatedTrack : track;
      }).toList();

      final updatedClip = clip.copyWith(audioTracks: updatedTracks);
      projectProvider.updateClip(updatedClip);
    }
  }
}