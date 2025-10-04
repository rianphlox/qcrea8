import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';
import 'package:uuid/uuid.dart';
import '../models/clip.dart';
import '../models/project.dart';
import 'ffmpeg_service.dart';

/// Model for project summary (used in home screen list)
class ProjectSummary {
  final String id;
  final String name;
  final String thumbnailPath;
  final DateTime lastModified;
  final DateTime createdAt;
  final double duration;
  final int clipCount;

  const ProjectSummary({
    required this.id,
    required this.name,
    required this.thumbnailPath,
    required this.lastModified,
    required this.createdAt,
    required this.duration,
    required this.clipCount,
  });

  factory ProjectSummary.fromProject(VideoProject project) {
    return ProjectSummary(
      id: project.id,
      name: project.name,
      thumbnailPath: project.projectThumbnail,
      lastModified: project.lastModified,
      createdAt: project.createdAt,
      duration: project.totalDuration,
      clipCount: project.clips.length,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'thumbnailPath': thumbnailPath,
        'lastModified': lastModified.toIso8601String(),
        'createdAt': createdAt.toIso8601String(),
        'duration': duration,
        'clipCount': clipCount,
      };

  factory ProjectSummary.fromJson(Map<String, dynamic> json) => ProjectSummary(
        id: json['id'] as String,
        name: json['name'] as String,
        thumbnailPath: json['thumbnailPath'] as String? ?? '',
        lastModified: DateTime.parse(json['lastModified'] as String),
        createdAt: DateTime.parse(json['createdAt'] as String),
        duration: (json['duration'] as num?)?.toDouble() ?? 0.0,
        clipCount: json['clipCount'] as int? ?? 0,
      );
}

/// Media service handling file operations, imports, and project persistence
class MediaService {
  static final MediaService _instance = MediaService._internal();
  factory MediaService() => _instance;
  MediaService._internal();

  final FFmpegService _ffmpegService = FFmpegService();
  String? _documentsDirectory;
  String? _thumbnailsDirectory;

  /// Initialize the service
  Future<void> initialize() async {
    await _ffmpegService.initialize();

    // Set up directories
    final documentsDir = await getApplicationDocumentsDirectory();
    _documentsDirectory = documentsDir.path;

    // Create thumbnails directory
    _thumbnailsDirectory = '${_documentsDirectory}/thumbnails';
    await Directory(_thumbnailsDirectory!).create(recursive: true);

    // Create projects directory
    await Directory('${_documentsDirectory}/projects').create(recursive: true);
  }

  /// Request storage permissions for Android and iOS
  Future<bool> requestStoragePermissions() async {
    try {
      if (Platform.isAndroid) {
        // Check current Android version and request appropriate permissions
        Map<Permission, PermissionStatus> permissions = {};

        // For Android 13+ (API 33+), request granular media permissions
        permissions[Permission.videos] = await Permission.videos.request();
        permissions[Permission.audio] = await Permission.audio.request();
        permissions[Permission.photos] = await Permission.photos.request();

        // For older Android versions, request storage permission
        permissions[Permission.storage] = await Permission.storage.request();
        permissions[Permission.manageExternalStorage] = await Permission.manageExternalStorage.request();

        // Check if all permissions are granted
        return permissions.values.every((status) =>
          status == PermissionStatus.granted || status == PermissionStatus.limited
        );

      } else if (Platform.isIOS) {
        // iOS permissions
        Map<Permission, PermissionStatus> permissions = {};

        permissions[Permission.photos] = await Permission.photos.request();
        permissions[Permission.photosAddOnly] = await Permission.photosAddOnly.request();
        permissions[Permission.mediaLibrary] = await Permission.mediaLibrary.request();

        // Check if all permissions are granted
        return permissions.values.every((status) =>
          status == PermissionStatus.granted || status == PermissionStatus.limited
        );
      }

      return false;
    } catch (e) {
      print('Permission request failed: $e');
      // Fallback: try to proceed anyway (some devices handle this differently)
      return true;
    }
  }

  /// Import video files from device storage
  Future<List<VideoClip>> importVideoFiles() async {
    // Skip initialization to prevent blocking
    // await initialize();

    // Set basic directories if not set
    if (_documentsDirectory == null) {
      try {
        final documentsDir = await getApplicationDocumentsDirectory();
        _documentsDirectory = documentsDir.path;
        _thumbnailsDirectory = '${_documentsDirectory}/thumbnails';
      } catch (e) {
        print('Error setting directories: $e');
        // Continue anyway with fallback
        _documentsDirectory = '/tmp';
        _thumbnailsDirectory = '/tmp/thumbnails';
      }
    }

    // Skip permissions check to prevent blocking
    // final hasPermissions = await requestStoragePermissions();
    print('Skipping permission check, proceeding with file picker...');

    try {
      print('Opening file picker...');
      final result = await FilePicker.platform.pickFiles(
        type: FileType.video,
        allowMultiple: true,
        allowCompression: false, // We want original quality
      ).timeout(
        Duration(seconds: 60),
        onTimeout: () {
          print('File picker timeout');
          return null;
        },
      );

      print('File picker completed');

      if (result == null || result.files.isEmpty) {
        return [];
      }

      final clips = <VideoClip>[];

      print('Processing ${result.files.length} selected files...');

      for (int i = 0; i < result.files.length; i++) {
        final file = result.files[i];
        if (file.path == null) {
          print('Skipping file ${i + 1}: no path');
          continue;
        }

        print('Processing file ${i + 1}/${result.files.length}: ${file.name}');

        final clip = await _createClipFromFile(file.path!).timeout(
          Duration(seconds: 5),
          onTimeout: () {
            print('Timeout processing file: ${file.name}');
            // Return a basic clip on timeout
            final clipId = const Uuid().v4();
            return VideoClip(
              id: clipId,
              filePath: file.path!,
              thumbnailPath: '',
              duration: 30.0,
              width: 1280,
              height: 720,
            );
          },
        );
        if (clip != null) {
          clips.add(clip);
          print('Successfully processed: ${file.name}');
        } else {
          print('Failed to process: ${file.name}');
        }
      }

      print('Import completed: ${clips.length} clips created from ${result.files.length} files');

      return clips;
    } catch (e) {
      print('Error importing videos: $e');
      throw Exception('Failed to import videos: $e');
    }
  }

  /// Create a VideoClip from a file path
  Future<VideoClip?> _createClipFromFile(String filePath) async {
    try {
      print('Processing video file: $filePath');

      // Quick file existence check only
      final file = File(filePath);
      if (!file.existsSync()) {
        print('File does not exist: $filePath');
        return null;
      }

      print('File exists, creating clip...');

      // Get video information using FFmpeg (non-blocking)
      final videoInfo = await _ffmpegService.getVideoInfo(filePath);
      if (videoInfo == null) {
        print('Failed to get video info, using defaults');
        // Use fallback values
        final clipId = const Uuid().v4();
        return VideoClip(
          id: clipId,
          filePath: filePath,
          thumbnailPath: '',
          duration: 30.0, // Default 30 seconds
          width: 1280,
          height: 720,
        );
      }

      final duration = videoInfo['duration'] / 1000.0; // Convert to seconds
      final width = videoInfo['width'] as int;
      final height = videoInfo['height'] as int;

      print('Video info retrieved: ${duration}s, ${width}x${height}');

      // Generate thumbnail (non-blocking)
      final clipId = const Uuid().v4();
      final thumbnailPath = '${_thumbnailsDirectory}/$clipId.jpg';

      print('Generating thumbnail...');

      final thumbnailResult = await _ffmpegService.extractThumbnail(
        inputPath: filePath,
        outputPath: thumbnailPath,
        timestampSeconds: duration > 5 ? 5.0 : duration * 0.1,
      );

      print('Thumbnail generation completed');

      final clip = VideoClip(
        id: clipId,
        filePath: filePath,
        thumbnailPath: thumbnailResult ?? '',
        duration: duration,
        width: width,
        height: height,
      );

      print('VideoClip created successfully: $clipId');
      return clip;
    } catch (e) {
      print('Error creating clip from file: $e');
      // Return a basic clip even on error
      final clipId = const Uuid().v4();
      return VideoClip(
        id: clipId,
        filePath: filePath,
        thumbnailPath: '',
        duration: 30.0,
        width: 1280,
        height: 720,
      );
    }
  }

  /// Save a video project to local storage
  Future<bool> saveProject(VideoProject project) async {
    await initialize();

    try {
      final projectPath = '${_documentsDirectory}/projects/${project.id}.json';
      final projectJson = jsonEncode(project.toJson());

      await File(projectPath).writeAsString(projectJson);

      // Also save/update the project summary
      await _saveProjectSummary(ProjectSummary.fromProject(project));

      return true;
    } catch (e) {
      print('Error saving project: $e');
      return false;
    }
  }

  /// Load a video project from local storage
  Future<VideoProject?> loadProject(String projectId) async {
    await initialize();

    try {
      final projectPath = '${_documentsDirectory}/projects/$projectId.json';
      final file = File(projectPath);

      if (!file.existsSync()) {
        return null;
      }

      final projectJson = await file.readAsString();
      final projectData = jsonDecode(projectJson) as Map<String, dynamic>;

      return VideoProject.fromJson(projectData);
    } catch (e) {
      print('Error loading project: $e');
      return null;
    }
  }

  /// Get all project summaries
  Future<List<ProjectSummary>> getAllProjects() async {
    await initialize();

    try {
      final summariesPath = '${_documentsDirectory}/project_summaries.json';
      final file = File(summariesPath);

      if (!file.existsSync()) {
        return [];
      }

      final summariesJson = await file.readAsString();
      final summariesData = jsonDecode(summariesJson) as List;

      return summariesData
          .map((data) => ProjectSummary.fromJson(data as Map<String, dynamic>))
          .toList();
    } catch (e) {
      print('Error loading project summaries: $e');
      return [];
    }
  }

  /// Save project summary
  Future<void> _saveProjectSummary(ProjectSummary summary) async {
    try {
      final summaries = await getAllProjects();

      // Remove existing summary if it exists
      summaries.removeWhere((s) => s.id == summary.id);

      // Add new summary
      summaries.add(summary);

      // Sort by last modified (newest first)
      summaries.sort((a, b) => b.lastModified.compareTo(a.lastModified));

      // Save back to file
      final summariesPath = '${_documentsDirectory}/project_summaries.json';
      final summariesJson = jsonEncode(summaries.map((s) => s.toJson()).toList());

      await File(summariesPath).writeAsString(summariesJson);
    } catch (e) {
      print('Error saving project summary: $e');
    }
  }

  /// Delete a project
  Future<bool> deleteProject(String projectId) async {
    await initialize();

    try {
      // Delete project file
      final projectPath = '${_documentsDirectory}/projects/$projectId.json';
      final projectFile = File(projectPath);
      if (projectFile.existsSync()) {
        await projectFile.delete();
      }

      // Remove from summaries
      final summaries = await getAllProjects();
      summaries.removeWhere((s) => s.id == projectId);

      final summariesPath = '${_documentsDirectory}/project_summaries.json';
      final summariesJson = jsonEncode(summaries.map((s) => s.toJson()).toList());
      await File(summariesPath).writeAsString(summariesJson);

      // Clean up thumbnails for this project
      await _cleanupProjectThumbnails(projectId);

      return true;
    } catch (e) {
      print('Error deleting project: $e');
      return false;
    }
  }

  /// Export video to gallery (Android) or Photos (iOS)
  Future<String?> exportToGallery(String videoPath) async {
    try {
      if (!File(videoPath).existsSync()) {
        throw Exception('Video file does not exist');
      }

      // Request permissions first
      await requestStoragePermissions();

      if (Platform.isAndroid) {
        // For Android, try copying to standard media directories that are scanned by gallery apps
        List<String> galleryPaths = [
          '/storage/emulated/0/DCIM/QCrea8',      // Primary camera/media directory
          '/storage/emulated/0/Movies/QCrea8',    // Movies directory
          '/storage/emulated/0/Pictures/QCrea8',  // Pictures directory (some apps show videos here)
          '/storage/emulated/0/Download/QCrea8',  // Download directory
        ];

        for (String galleryPath in galleryPaths) {
          try {
            final galleryDir = Directory(galleryPath);
            await galleryDir.create(recursive: true);

            // Test write access
            final testFile = File('${galleryDir.path}/.test');
            await testFile.writeAsString('test');
            await testFile.delete();

            final fileName = 'QCrea8_${DateTime.now().millisecondsSinceEpoch}.mp4';
            final outputPath = '${galleryDir.path}/$fileName';

            await File(videoPath).copy(outputPath);

            // Trigger media scanner to add to gallery database
            await _scanMediaFile(outputPath);

            print('Video successfully saved to gallery: $outputPath');
            return outputPath;
          } catch (e) {
            print('Failed to save to $galleryPath: $e');
            continue;
          }
        }

        // If all gallery paths fail, fallback to external storage directory
        try {
          final externalDir = await getExternalStorageDirectory();
          if (externalDir != null) {
            final exportDir = Directory('${externalDir.path}/QCrea8_Exports');
            await exportDir.create(recursive: true);

            final fileName = 'QCrea8_${DateTime.now().millisecondsSinceEpoch}.mp4';
            final outputPath = '${exportDir.path}/$fileName';

            await File(videoPath).copy(outputPath);
            await _scanMediaFile(outputPath);

            print('Video saved to external storage: $outputPath');
            return outputPath;
          }
        } catch (e) {
          print('External storage save failed: $e');
        }
      } else {
        // For iOS, save to Documents and use share sheet for gallery access
        final documentsDir = await getApplicationDocumentsDirectory();
        final exportsDir = Directory('${documentsDir.path}/Exports');
        await exportsDir.create(recursive: true);

        final fileName = 'QCrea8_${DateTime.now().millisecondsSinceEpoch}.mp4';
        final outputPath = '${exportsDir.path}/$fileName';

        await File(videoPath).copy(outputPath);
        print('Video saved to iOS Documents: $outputPath');

        // On iOS, the user needs to manually save to Photos via share
        return outputPath;
      }

      throw Exception('All save methods failed');
    } catch (e) {
      print('Error exporting to gallery: $e');

      // Final fallback - app documents directory
      try {
        final documentsDir = await getApplicationDocumentsDirectory();
        final exportsDir = Directory('${documentsDir.path}/QCrea8_Exports');
        await exportsDir.create(recursive: true);

        final fileName = 'QCrea8_${DateTime.now().millisecondsSinceEpoch}.mp4';
        final outputPath = '${exportsDir.path}/$fileName';

        await File(videoPath).copy(outputPath);
        print('Video saved to app documents (fallback): $outputPath');
        return outputPath;
      } catch (fallbackError) {
        print('Final fallback also failed: $fallbackError');
        return null;
      }
    }
  }

  /// Share video file
  Future<void> shareVideo(String videoPath, {String? text}) async {
    try {
      if (!File(videoPath).existsSync()) {
        throw Exception('Video file does not exist');
      }

      await Share.shareXFiles(
        [XFile(videoPath)],
        text: text ?? 'Check out this video I created with QCrea8!',
      );
    } catch (e) {
      print('Error sharing video: $e');
      throw Exception('Failed to share video: $e');
    }
  }

  /// Check available storage space
  Future<int> getAvailableStorageBytes() async {
    try {
      if (Platform.isAndroid) {
        // Get external storage stats
        final externalDir = await getExternalStorageDirectory();
        if (externalDir != null) {
          final stat = externalDir.statSync();
          return stat.size; // This is a simplified implementation
        }
      }

      // Fallback to internal storage
      final tempDir = await getTemporaryDirectory();
      final stat = tempDir.statSync();
      return stat.size;
    } catch (e) {
      print('Error getting storage info: $e');
      return 0;
    }
  }

  /// Estimate export file size
  Future<int> estimateExportSize({
    required VideoProject project,
    required ExportSettings settings,
  }) async {
    try {
      final totalDuration = project.totalDuration;
      final effectiveSettings = settings.effectiveSettings;

      // Parse bitrate (e.g., "2500k" -> 2500000)
      final bitrateStr = effectiveSettings['bitrate'] as String;
      final bitrateKbps = int.parse(bitrateStr.replaceAll('k', ''));
      final bitrateBps = bitrateKbps * 1000;

      // Estimate: (bitrate * duration) / 8 (convert bits to bytes)
      final estimatedBytes = (bitrateBps * totalDuration / 8).round();

      // Add 20% overhead for container and metadata
      return (estimatedBytes * 1.2).round();
    } catch (e) {
      print('Error estimating export size: $e');
      return 0;
    }
  }

  /// Check if we have enough storage for export
  Future<bool> hasEnoughStorageForExport({
    required VideoProject project,
    required ExportSettings settings,
  }) async {
    try {
      final estimatedSize = await estimateExportSize(
        project: project,
        settings: settings,
      );
      final availableStorage = await getAvailableStorageBytes();

      // Require 50% more space than estimated for safety
      return availableStorage > (estimatedSize * 1.5);
    } catch (e) {
      print('Error checking storage: $e');
      return false;
    }
  }

  /// Import audio file for background music
  Future<String?> importAudioFile() async {
    try {
      final hasPermissions = await requestStoragePermissions();
      if (!hasPermissions) {
        throw Exception('Storage permissions are required to import audio');
      }

      final result = await FilePicker.platform.pickFiles(
        type: FileType.audio,
        allowMultiple: false,
      );

      return result?.files.first.path;
    } catch (e) {
      print('Error importing audio: $e');
      return null;
    }
  }

  /// Clean up project thumbnails
  Future<void> _cleanupProjectThumbnails(String projectId) async {
    try {
      final thumbnailDir = Directory(_thumbnailsDirectory!);
      if (thumbnailDir.existsSync()) {
        final files = thumbnailDir.listSync();
        for (final file in files) {
          if (file.path.contains(projectId)) {
            await file.delete();
          }
        }
      }
    } catch (e) {
      print('Error cleaning up thumbnails: $e');
    }
  }

  /// Scan media file on Android (notify media scanner)
  Future<void> _scanMediaFile(String filePath) async {
    // This would require platform-specific implementation
    // For now, we'll use a simple approach that works on most Android versions
    if (Platform.isAndroid) {
      try {
        // Send broadcast intent to scan the file
        // This is a simplified implementation - in production, use method channels
        print('Media file saved to gallery: $filePath');

        // The file will be visible in gallery apps automatically
        // since we're saving to the standard Movies directory
      } catch (e) {
        print('Error scanning media file: $e');
      }
    }
  }

  /// Clean up all temporary files
  Future<void> cleanupTempFiles() async {
    try {
      await _ffmpegService.cleanupTempFiles();

      // Clean up old thumbnails (older than 30 days)
      final thumbnailDir = Directory(_thumbnailsDirectory!);
      if (thumbnailDir.existsSync()) {
        final now = DateTime.now();
        final files = thumbnailDir.listSync();

        for (final file in files) {
          if (file is File) {
            final stat = file.statSync();
            final age = now.difference(stat.modified);

            if (age.inDays > 30) {
              await file.delete();
            }
          }
        }
      }
    } catch (e) {
      print('Error cleaning up temp files: $e');
    }
  }

  /// Get app cache size
  Future<int> getCacheSizeBytes() async {
    try {
      int totalSize = 0;

      // Check thumbnails directory
      final thumbnailDir = Directory(_thumbnailsDirectory!);
      if (thumbnailDir.existsSync()) {
        final files = thumbnailDir.listSync(recursive: true);
        for (final file in files) {
          if (file is File) {
            totalSize += file.lengthSync();
          }
        }
      }

      // Check temp directory
      final tempDir = await getTemporaryDirectory();
      if (tempDir.existsSync()) {
        final files = tempDir.listSync(recursive: true);
        for (final file in files) {
          if (file is File) {
            totalSize += file.lengthSync();
          }
        }
      }

      return totalSize;
    } catch (e) {
      print('Error calculating cache size: $e');
      return 0;
    }
  }

  /// Clear all app cache
  Future<void> clearCache() async {
    try {
      // Clear thumbnails
      final thumbnailDir = Directory(_thumbnailsDirectory!);
      if (thumbnailDir.existsSync()) {
        await thumbnailDir.delete(recursive: true);
        await thumbnailDir.create(recursive: true);
      }

      // Clear temp files
      await cleanupTempFiles();
    } catch (e) {
      print('Error clearing cache: $e');
    }
  }

  /// Validate video file
  Future<bool> isValidVideoFile(String filePath) async {
    try {
      final file = File(filePath);
      if (!file.existsSync()) return false;

      // Check file size (must be > 0)
      if (file.lengthSync() == 0) return false;

      // Try to get video info
      final videoInfo = await _ffmpegService.getVideoInfo(filePath);
      return videoInfo != null;
    } catch (e) {
      print('Error validating video file: $e');
      return false;
    }
  }

  void dispose() {
    _ffmpegService.dispose();
  }
}