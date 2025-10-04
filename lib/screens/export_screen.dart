import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:io';
import '../providers/project_provider.dart';
import '../services/ffmpeg_service.dart';
import '../services/media_service.dart';
import '../models/project.dart';

class ExportScreen extends StatefulWidget {
  const ExportScreen({super.key});

  @override
  State<ExportScreen> createState() => _ExportScreenState();
}

class _ExportScreenState extends State<ExportScreen> {
  ExportQuality _selectedQuality = ExportQuality.medium720p;
  bool _isExporting = false;
  double _exportProgress = 0.0;
  String? _exportError;
  String? _exportedFilePath;

  @override
  Widget build(BuildContext context) {
    return Consumer<ProjectProvider>(
      builder: (context, projectProvider, child) {
        final project = projectProvider.currentProject;

        if (project == null || project.clips.isEmpty) {
          return Scaffold(
            appBar: AppBar(title: const Text('Export')),
            body: const Center(
              child: Text('No clips to export'),
            ),
          );
        }

        return Scaffold(
          appBar: AppBar(
            title: const Text('Export Video'),
          ),
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Project info
                _buildProjectInfo(project),
                const SizedBox(height: 24),

                // Export settings
                _buildExportSettings(),
                const SizedBox(height: 24),

                // Export button
                if (!_isExporting) ...[
                  _buildExportButton(project),
                ] else ...[
                  _buildExportProgress(),
                ],

                const Spacer(),

                // Export result
                if (_exportedFilePath != null) _buildExportResult(),
                if (_exportError != null) _buildExportError(),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildProjectInfo(VideoProject project) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Project: ${project.name}',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  Icons.video_library,
                  size: 16,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text('${project.clips.length} clips'),
                const SizedBox(width: 24),
                const Icon(Icons.schedule, size: 16),
                const SizedBox(width: 8),
                Text(_formatDuration(project.totalDuration)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExportSettings() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Export Settings',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),

            // Quality selection
            ...ExportQuality.values.map((quality) {
              final settings = quality.settings;
              return RadioListTile<ExportQuality>(
                title: Text(quality.name),
                subtitle: Text(
                  '${settings['width']}x${settings['height']} • ${settings['bitrate']}',
                ),
                value: quality,
                groupValue: _selectedQuality,
                onChanged: (value) {
                  setState(() {
                    _selectedQuality = value!;
                  });
                },
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildExportButton(VideoProject project) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: () => _startExport(project),
        icon: const Icon(Icons.ios_share),
        label: const Text('Start Export'),
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 16),
        ),
      ),
    );
  }

  Widget _buildExportProgress() {
    return Column(
      children: [
        LinearProgressIndicator(value: _exportProgress),
        const SizedBox(height: 16),
        Text(
          'Exporting... ${(_exportProgress * 100).toInt()}%',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        Text(
          'This may take several minutes depending on video length and quality.',
          style: Theme.of(context).textTheme.bodySmall,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),
        OutlinedButton(
          onPressed: _cancelExport,
          child: const Text('Cancel'),
        ),
      ],
    );
  }

  Widget _buildExportResult() {
    return Card(
      color: Colors.green.withValues(alpha: 0.1),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.check_circle,
                  color: Colors.green,
                ),
                const SizedBox(width: 8),
                Text(
                  'Export Successful!',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Colors.green,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Video saved to device Photos gallery and accessible in all gallery apps',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _shareVideo,
                    icon: const Icon(Icons.share),
                    label: const Text('Share'),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _openVideoLocation,
                    icon: const Icon(Icons.folder_open),
                    label: const Text('Open Folder'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.of(context).popUntil((route) => route.isFirst);
                },
                icon: const Icon(Icons.home),
                label: const Text('Back to Home'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExportError() {
    return Card(
      color: Colors.red.withValues(alpha: 0.1),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.error, color: Colors.red),
                const SizedBox(width: 8),
                Text(
                  'Export Failed',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Colors.red,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              _exportError!,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () {
                setState(() {
                  _exportError = null;
                });
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _startExport(VideoProject project) async {
    setState(() {
      _isExporting = true;
      _exportProgress = 0.0;
      _exportError = null;
      _exportedFilePath = null;
    });

    try {
      final ffmpegService = context.read<FFmpegService>();
      final mediaService = context.read<MediaService>();

      // Check available storage (skip for now to avoid false negatives)
      final exportSettings = ExportSettings(quality: _selectedQuality);
      print('Starting export with settings: ${exportSettings.quality.name}');

      // Skip storage check as it's giving false negatives
      // In production, implement proper storage detection

      // Generate output path in a user-accessible location
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      Directory outputDir;

      try {
        // Try to use external storage on Android
        if (Platform.isAndroid) {
          outputDir = Directory('/storage/emulated/0/Movies/QCrea8');
        } else {
          // iOS or other platforms - use app documents
          final documentsDir = await getApplicationDocumentsDirectory();
          outputDir = Directory('${documentsDir.path}/QCrea8/Exports');
        }

        await outputDir.create(recursive: true);
        print('Export directory created: ${outputDir.path}');
      } catch (e) {
        // Fallback to app documents directory
        final documentsDir = await getApplicationDocumentsDirectory();
        outputDir = Directory('${documentsDir.path}/QCrea8/Exports');
        await outputDir.create(recursive: true);
        print('Using fallback export directory: ${outputDir.path}');
      }

      final sanitizedName = project.name.replaceAll(RegExp(r'[^\w\s-]'), '');
      final outputPath = '${outputDir.path}/exported_${sanitizedName}_$timestamp.mp4';
      print('Export output path: $outputPath');

      // Start export
      final exportedPath = await ffmpegService.exportProject(
        project: project,
        settings: exportSettings,
        outputPath: outputPath,
        onProgress: (progress) {
          setState(() {
            _exportProgress = progress;
          });
        },
      );

      if (exportedPath != null && exportedPath == 'success') {
        // Verify the output file was actually created
        final outputFile = File(outputPath);
        if (await outputFile.exists()) {
          final fileSize = await outputFile.length();
          print('Export completed successfully: $outputPath (${fileSize} bytes)');

          // Save to phone gallery
          final galleryPath = await mediaService.exportToGallery(outputPath);
          print('Gallery save result: $galleryPath');

          setState(() {
            _exportedFilePath = galleryPath ?? outputPath;
            _isExporting = false;
          });

          // Show success message with better feedback
          if (mounted) {
            String message;
            if (galleryPath != null) {
              if (galleryPath == outputPath) {
                // Direct gallery save successful
                message = 'Video saved to Photos gallery!';
              } else {
                // Fallback save successful
                message = 'Video saved to device storage!';
              }
            } else {
              message = 'Video exported but could not save to gallery. Check app permissions.';
            }

            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(message),
                backgroundColor: galleryPath != null ? Colors.green : Colors.orange,
                duration: const Duration(seconds: 4),
                action: galleryPath == null
                    ? SnackBarAction(
                        label: 'Settings',
                        onPressed: () => openAppSettings(),
                      )
                    : null,
              ),
            );
          }
        } else {
          throw Exception('Export completed but output file not found');
        }
      } else {
        throw Exception('Export failed - FFmpeg returned: $exportedPath');
      }
    } catch (e) {
      print('Export error: $e');
      setState(() {
        _exportError = e.toString().replaceAll('Exception: ', '');
        _isExporting = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Export failed: ${_exportError}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    }
  }

  void _cancelExport() {
    // Cancel export would need session ID tracking
    // For now, just reset the UI state

    setState(() {
      _isExporting = false;
      _exportProgress = 0.0;
    });
  }

  Future<void> _shareVideo() async {
    if (_exportedFilePath == null) return;

    try {
      final file = File(_exportedFilePath!);
      if (await file.exists()) {
        await Share.shareXFiles(
          [XFile(_exportedFilePath!)],
          text: 'Check out this video I created with QCrea8!',
          subject: 'Video from QCrea8',
        );
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Video file not found')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to share video: $e')),
        );
      }
    }
  }

  Future<void> _openVideoLocation() async {
    if (_exportedFilePath == null) return;

    try {
      final file = File(_exportedFilePath!);
      if (await file.exists()) {
        // Try to open the file with the default app
        final result = await OpenFilex.open(_exportedFilePath!);

        if (result.type != ResultType.done) {
          // If opening the file fails, try to open the containing folder
          final directory = file.parent.path;
          final folderResult = await OpenFilex.open(directory);

          if (folderResult.type != ResultType.done && mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Cannot open file or folder: ${result.message}')),
            );
          }
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Video file not found')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to open video location: $e')),
        );
      }
    }
  }

  String _formatDuration(double seconds) {
    final duration = Duration(seconds: seconds.round());
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final secs = duration.inSeconds.remainder(60);

    if (hours > 0) {
      return '${hours}h ${minutes}m ${secs}s';
    } else if (minutes > 0) {
      return '${minutes}m ${secs}s';
    } else {
      return '${secs}s';
    }
  }
}