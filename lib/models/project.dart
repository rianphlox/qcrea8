import 'package:uuid/uuid.dart';
import 'clip.dart';

/// Export quality preset options
enum ExportQuality {
  low480p,
  medium720p,
  high1080p,
}

extension ExportQualityExtension on ExportQuality {
  String get name {
    switch (this) {
      case ExportQuality.low480p:
        return '480p (Fast)';
      case ExportQuality.medium720p:
        return '720p (Balanced)';
      case ExportQuality.high1080p:
        return '1080p (High Quality)';
    }
  }

  Map<String, dynamic> get settings {
    switch (this) {
      case ExportQuality.low480p:
        return {
          'width': 854,
          'height': 480,
          'bitrate': '1000k',
          'crf': 28,
          'preset': 'fast',
        };
      case ExportQuality.medium720p:
        return {
          'width': 1280,
          'height': 720,
          'bitrate': '2500k',
          'crf': 23,
          'preset': 'medium',
        };
      case ExportQuality.high1080p:
        return {
          'width': 1920,
          'height': 1080,
          'bitrate': '5000k',
          'crf': 20,
          'preset': 'slow',
        };
    }
  }
}

/// Represents export settings for the final video
class ExportSettings {
  final ExportQuality quality;
  final int customWidth;
  final int customHeight;
  final String customBitrate;
  final int customCrf;
  final String preset;
  final bool useCustomSettings;

  const ExportSettings({
    this.quality = ExportQuality.medium720p,
    this.customWidth = 1280,
    this.customHeight = 720,
    this.customBitrate = '2500k',
    this.customCrf = 23,
    this.preset = 'medium',
    this.useCustomSettings = false,
  });

  Map<String, dynamic> get effectiveSettings {
    if (useCustomSettings) {
      return {
        'width': customWidth,
        'height': customHeight,
        'bitrate': customBitrate,
        'crf': customCrf,
        'preset': preset,
      };
    }
    return quality.settings;
  }

  Map<String, dynamic> toJson() => {
        'quality': quality.index,
        'customWidth': customWidth,
        'customHeight': customHeight,
        'customBitrate': customBitrate,
        'customCrf': customCrf,
        'preset': preset,
        'useCustomSettings': useCustomSettings,
      };

  factory ExportSettings.fromJson(Map<String, dynamic> json) => ExportSettings(
        quality: ExportQuality.values[json['quality'] as int],
        customWidth: json['customWidth'] as int,
        customHeight: json['customHeight'] as int,
        customBitrate: json['customBitrate'] as String,
        customCrf: json['customCrf'] as int,
        preset: json['preset'] as String,
        useCustomSettings: json['useCustomSettings'] as bool,
      );

  ExportSettings copyWith({
    ExportQuality? quality,
    int? customWidth,
    int? customHeight,
    String? customBitrate,
    int? customCrf,
    String? preset,
    bool? useCustomSettings,
  }) =>
      ExportSettings(
        quality: quality ?? this.quality,
        customWidth: customWidth ?? this.customWidth,
        customHeight: customHeight ?? this.customHeight,
        customBitrate: customBitrate ?? this.customBitrate,
        customCrf: customCrf ?? this.customCrf,
        preset: preset ?? this.preset,
        useCustomSettings: useCustomSettings ?? this.useCustomSettings,
      );
}

/// Represents an undo/redo action
class ProjectAction {
  final String id;
  final String type;
  final Map<String, dynamic> data;
  final DateTime timestamp;

  ProjectAction({
    String? id,
    required this.type,
    required this.data,
    DateTime? timestamp,
  })  : id = id ?? const Uuid().v4(),
        timestamp = timestamp ?? DateTime.now();

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type,
        'data': data,
        'timestamp': timestamp.toIso8601String(),
      };

  factory ProjectAction.fromJson(Map<String, dynamic> json) => ProjectAction(
        id: json['id'] as String,
        type: json['type'] as String,
        data: json['data'] as Map<String, dynamic>,
        timestamp: DateTime.parse(json['timestamp'] as String),
      );
}

/// Main project model containing all clips and settings
class VideoProject {
  final String id;
  final String name;
  final List<VideoClip> clips;
  final ExportSettings exportSettings;
  final List<ProjectAction> undoStack;
  final List<ProjectAction> redoStack;
  final String thumbnailPath;
  final DateTime createdAt;
  final DateTime lastModified;
  final double projectDuration; // Calculated total duration

  VideoProject({
    String? id,
    required this.name,
    this.clips = const [],
    this.exportSettings = const ExportSettings(),
    this.undoStack = const [],
    this.redoStack = const [],
    this.thumbnailPath = '',
    DateTime? createdAt,
    DateTime? lastModified,
  })  : id = id ?? const Uuid().v4(),
        createdAt = createdAt ?? DateTime.now(),
        lastModified = lastModified ?? DateTime.now(),
        projectDuration = clips.fold(0.0, (sum, clip) => sum + clip.effectiveDuration);

  /// Get total project duration
  double get totalDuration => clips.fold(0.0, (sum, clip) => sum + clip.effectiveDuration);

  /// Check if project has any clips
  bool get isEmpty => clips.isEmpty;

  /// Check if undo is available
  bool get canUndo => undoStack.isNotEmpty;

  /// Check if redo is available
  bool get canRedo => redoStack.isNotEmpty;

  /// Get project thumbnail (first clip's thumbnail or empty)
  String get projectThumbnail => clips.isNotEmpty ? clips.first.thumbnailPath : '';

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'clips': clips.map((c) => c.toJson()).toList(),
        'exportSettings': exportSettings.toJson(),
        'undoStack': undoStack.map((a) => a.toJson()).toList(),
        'redoStack': redoStack.map((a) => a.toJson()).toList(),
        'thumbnailPath': thumbnailPath,
        'createdAt': createdAt.toIso8601String(),
        'lastModified': lastModified.toIso8601String(),
      };

  factory VideoProject.fromJson(Map<String, dynamic> json) => VideoProject(
        id: json['id'] as String,
        name: json['name'] as String,
        clips: (json['clips'] as List)
            .map((c) => VideoClip.fromJson(c as Map<String, dynamic>))
            .toList(),
        exportSettings: ExportSettings.fromJson(json['exportSettings'] as Map<String, dynamic>),
        undoStack: (json['undoStack'] as List)
            .map((a) => ProjectAction.fromJson(a as Map<String, dynamic>))
            .toList(),
        redoStack: (json['redoStack'] as List)
            .map((a) => ProjectAction.fromJson(a as Map<String, dynamic>))
            .toList(),
        thumbnailPath: json['thumbnailPath'] as String? ?? '',
        createdAt: DateTime.parse(json['createdAt'] as String),
        lastModified: DateTime.parse(json['lastModified'] as String),
      );

  VideoProject copyWith({
    String? name,
    List<VideoClip>? clips,
    ExportSettings? exportSettings,
    List<ProjectAction>? undoStack,
    List<ProjectAction>? redoStack,
    String? thumbnailPath,
  }) =>
      VideoProject(
        id: id,
        name: name ?? this.name,
        clips: clips ?? this.clips,
        exportSettings: exportSettings ?? this.exportSettings,
        undoStack: undoStack ?? this.undoStack,
        redoStack: redoStack ?? this.redoStack,
        thumbnailPath: thumbnailPath ?? this.thumbnailPath,
        createdAt: createdAt,
        lastModified: DateTime.now(),
      );

  /// Add a clip to the project
  VideoProject addClip(VideoClip clip) {
    return copyWith(clips: [...clips, clip]);
  }

  /// Remove a clip from the project
  VideoProject removeClip(String clipId) {
    return copyWith(clips: clips.where((c) => c.id != clipId).toList());
  }

  /// Update a clip in the project
  VideoProject updateClip(VideoClip updatedClip) {
    final updatedClips = clips.map((c) => c.id == updatedClip.id ? updatedClip : c).toList();
    return copyWith(clips: updatedClips);
  }

  /// Reorder clips in the timeline
  VideoProject reorderClips(int oldIndex, int newIndex) {
    final newClips = List<VideoClip>.from(clips);
    final clip = newClips.removeAt(oldIndex);
    newClips.insert(newIndex, clip);
    return copyWith(clips: newClips);
  }

  /// Add an action to the undo stack
  VideoProject pushAction(ProjectAction action) {
    final newUndoStack = [...undoStack, action];
    // Keep only last 10 actions
    if (newUndoStack.length > 10) {
      newUndoStack.removeAt(0);
    }
    return copyWith(undoStack: newUndoStack, redoStack: []);
  }

  /// Perform undo operation
  VideoProject undo() {
    if (!canUndo) return this;

    final lastAction = undoStack.last;
    final newUndoStack = undoStack.sublist(0, undoStack.length - 1);
    final newRedoStack = [...redoStack, lastAction];

    return copyWith(undoStack: newUndoStack, redoStack: newRedoStack);
  }

  /// Perform redo operation
  VideoProject redo() {
    if (!canRedo) return this;

    final lastAction = redoStack.last;
    final newRedoStack = redoStack.sublist(0, redoStack.length - 1);
    final newUndoStack = [...undoStack, lastAction];

    return copyWith(undoStack: newUndoStack, redoStack: newRedoStack);
  }
}