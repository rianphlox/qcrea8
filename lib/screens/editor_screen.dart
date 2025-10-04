import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';
import '../providers/project_provider.dart';
import '../models/project.dart';
import '../models/clip.dart';
import '../services/media_service.dart';
import '../widgets/timeline_widget.dart';
import '../widgets/video_player_widget.dart';
import '../widgets/toolbar_widget.dart';
import 'trim_screen.dart';
import 'audio_screen.dart';
import 'filter_screen.dart';
import 'export_screen.dart';

class EditorScreen extends StatefulWidget {
  final VideoProject? project;

  const EditorScreen({super.key, this.project});

  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  VideoPlayerController? _videoController;
  double _currentPosition = 0.0;
  bool _isPlaying = false;
  String? _selectedClipId;

  @override
  void initState() {
    super.initState();
    if (widget.project != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        context.read<ProjectProvider>().loadProject(widget.project!.id);
      });
    }
  }

  @override
  void dispose() {
    _videoController?.dispose();
    super.dispose();
  }

  Future<void> _importMedia() async {
    try {
      // Show loading dialog
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const AlertDialog(
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Importing videos...'),
            ],
          ),
        ),
      );

      final mediaService = context.read<MediaService>();
      final clips = await mediaService.importVideoFiles();

      if (mounted) {
        Navigator.pop(context); // Close loading dialog
      }

      if (clips.isNotEmpty) {
        final projectProvider = context.read<ProjectProvider>();
        for (final clip in clips) {
          projectProvider.addClip(clip);
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Imported ${clips.length} video(s)')),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('No videos were imported')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context); // Close loading dialog if still open

        String errorMessage = 'Error importing media';

        if (e.toString().contains('permissions')) {
          errorMessage = 'Please grant storage permissions to import videos. Go to Settings > Apps > QCrea8 Video Editor > Permissions and enable storage access.';
        } else if (e.toString().contains('No file selected') || e.toString().contains('User canceled')) {
          // User cancelled, don't show error
          return;
        } else {
          errorMessage = 'Error importing media: ${e.toString()}';
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            duration: const Duration(seconds: 5),
            action: SnackBarAction(
              label: 'OK',
              onPressed: () {
                ScaffoldMessenger.of(context).hideCurrentSnackBar();
              },
            ),
          ),
        );
      }
    }
  }

  Future<void> _saveProject() async {
    final projectProvider = context.read<ProjectProvider>();
    await projectProvider.saveProject();

    if (mounted) {
      if (projectProvider.error != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(projectProvider.error!)),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Project saved successfully')),
        );
      }
    }
  }

  void _onClipSelected(String? clipId) {
    setState(() {
      _selectedClipId = clipId;
    });
  }

  void _onPositionChanged(double position) {
    setState(() {
      _currentPosition = position;
    });
  }

  void _onToolAction(String action) {
    final projectProvider = context.read<ProjectProvider>();

    switch (action) {
      case 'trim':
        if (_selectedClipId != null) {
          _navigateToTrimScreen();
        } else {
          _showNoClipSelectedMessage();
        }
        break;
      case 'audio':
        _navigateToAudioScreen();
        break;
      case 'filters':
        if (_selectedClipId != null) {
          _navigateToFilterScreen();
        } else {
          _showNoClipSelectedMessage();
        }
        break;
      case 'export':
        if (projectProvider.currentProject?.clips.isNotEmpty == true) {
          _navigateToExportScreen();
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Add clips to export the project')),
          );
        }
        break;
      case 'crop':
        if (_selectedClipId != null) {
          _navigateToCropScreen();
        } else {
          _showNoClipSelectedMessage();
        }
        break;
      case 'speed':
        if (_selectedClipId != null) {
          _navigateToSpeedScreen();
        } else {
          _showNoClipSelectedMessage();
        }
        break;
      case 'undo':
        projectProvider.undo();
        break;
      case 'redo':
        projectProvider.redo();
        break;
    }
  }

  void _navigateToTrimScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => TrimScreen(clipId: _selectedClipId!),
      ),
    );
  }

  void _navigateToAudioScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const AudioScreen(),
      ),
    );
  }

  void _navigateToFilterScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => FilterScreen(clipId: _selectedClipId!),
      ),
    );
  }

  void _navigateToExportScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const ExportScreen(),
      ),
    );
  }

  void _navigateToCropScreen() {
    final provider = context.read<ProjectProvider>();
    final project = provider.currentProject;

    if (project == null || _selectedClipId == null) return;

    final clip = project.clips.firstWhere((c) => c.id == _selectedClipId);

    // Crop parameters
    double cropX = clip.cropX ?? 0;
    double cropY = clip.cropY ?? 0;
    double cropWidth = clip.cropWidth ?? clip.width.toDouble();
    double cropHeight = clip.cropHeight ?? clip.height.toDouble();
    int rotation = clip.rotation ?? 0;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Crop & Rotate Video'),
        content: StatefulBuilder(
          builder: (context, setState) => SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Crop settings
                Text('Crop Position'),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        decoration: InputDecoration(labelText: 'X'),
                        keyboardType: TextInputType.number,
                        controller: TextEditingController(text: cropX.toString()),
                        onChanged: (value) => cropX = double.tryParse(value) ?? cropX,
                      ),
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        decoration: InputDecoration(labelText: 'Y'),
                        keyboardType: TextInputType.number,
                        controller: TextEditingController(text: cropY.toString()),
                        onChanged: (value) => cropY = double.tryParse(value) ?? cropY,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 16),
                Text('Crop Size'),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        decoration: InputDecoration(labelText: 'Width'),
                        keyboardType: TextInputType.number,
                        controller: TextEditingController(text: cropWidth.toString()),
                        onChanged: (value) => cropWidth = double.tryParse(value) ?? cropWidth,
                      ),
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        decoration: InputDecoration(labelText: 'Height'),
                        keyboardType: TextInputType.number,
                        controller: TextEditingController(text: cropHeight.toString()),
                        onChanged: (value) => cropHeight = double.tryParse(value) ?? cropHeight,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 16),
                Text('Rotation: ${rotation}°'),
                Slider(
                  value: rotation.toDouble(),
                  min: 0,
                  max: 360,
                  divisions: 8,
                  onChanged: (value) {
                    setState(() {
                      rotation = value.toInt();
                    });
                  },
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              provider.cropClip(_selectedClipId!, cropX, cropY, cropWidth, cropHeight);
              if (rotation != (clip.rotation ?? 0)) {
                final updatedClip = clip.copyWith(rotation: rotation);
                provider.updateClip(updatedClip);
              }
              Navigator.pop(context);

              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Crop and rotation applied to clip')),
              );
            },
            child: const Text('Apply'),
          ),
        ],
      ),
    );
  }

  void _navigateToSpeedScreen() {
    double currentSpeed = 1.0;
    final provider = context.read<ProjectProvider>();
    final project = provider.currentProject;

    if (project != null && _selectedClipId != null) {
      final clip = project.clips.firstWhere((c) => c.id == _selectedClipId);
      currentSpeed = clip.speed;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Adjust Speed'),
        content: StatefulBuilder(
          builder: (context, setState) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Speed: ${currentSpeed.toStringAsFixed(1)}x'),
              Slider(
                value: currentSpeed,
                min: 0.25,
                max: 4.0,
                divisions: 15,
                onChanged: (value) {
                  setState(() {
                    currentSpeed = value;
                  });
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              if (_selectedClipId != null) {
                provider.setClipSpeed(_selectedClipId!, currentSpeed);
              }
              Navigator.pop(context);
            },
            child: const Text('Apply'),
          ),
        ],
      ),
    );
  }

  void _showNoClipSelectedMessage() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Please select a clip first')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ProjectProvider>(
      builder: (context, projectProvider, child) {
        if (projectProvider.isLoading) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final project = projectProvider.currentProject;
        if (project == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Editor')),
            body: const Center(
              child: Text('No project loaded'),
            ),
          );
        }

        return Scaffold(
          appBar: AppBar(
            title: Text(project.name),
            actions: [
              IconButton(
                icon: const Icon(Icons.add_photo_alternate),
                onPressed: _importMedia,
                tooltip: 'Import Media',
              ),
              IconButton(
                icon: const Icon(Icons.save),
                onPressed: _saveProject,
                tooltip: 'Save Project',
              ),
              IconButton(
                icon: const Icon(Icons.ios_share),
                onPressed: () => _onToolAction('export'),
                tooltip: 'Export',
              ),
            ],
          ),
          body: Column(
            children: [
              // Video Preview
              Expanded(
                flex: 3,
                child: Container(
                  color: Colors.black,
                  child: project.clips.isNotEmpty
                      ? VideoPlayerWidget(
                          clips: project.clips,
                          currentPosition: _currentPosition,
                          onPositionChanged: _onPositionChanged,
                        )
                      : _buildEmptyPreview(),
                ),
              ),
              // Timeline
              Expanded(
                flex: 2,
                child: Container(
                  color: Theme.of(context).colorScheme.surface,
                  child: project.clips.isNotEmpty
                      ? TimelineWidget(
                          clips: project.clips,
                          currentPosition: _currentPosition,
                          selectedClipId: _selectedClipId,
                          onClipSelected: _onClipSelected,
                          onPositionChanged: _onPositionChanged,
                          onClipReordered: (oldIndex, newIndex) {
                            final projectProvider = context.read<ProjectProvider>();
                            projectProvider.reorderClips(oldIndex, newIndex);
                          },
                        )
                      : _buildEmptyTimeline(),
                ),
              ),
              // Toolbar
              ToolbarWidget(
                canUndo: projectProvider.canUndo,
                canRedo: projectProvider.canRedo,
                hasSelectedClip: _selectedClipId != null,
                onAction: _onToolAction,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildEmptyPreview() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.video_library_outlined,
            size: 80,
            color: Colors.white.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 16),
          Text(
            'No Media',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              color: Colors.white70,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Import videos to start editing',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: Colors.white54,
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _importMedia,
            icon: const Icon(Icons.add_photo_alternate),
            label: const Text('Import Media'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyTimeline() {
    return Center(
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
    );
  }
}