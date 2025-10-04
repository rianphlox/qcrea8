import 'package:uuid/uuid.dart';

/// Represents video filters that can be applied to clips
class VideoFilter {
  final String name;
  final Map<String, double> parameters;

  const VideoFilter({
    required this.name,
    required this.parameters,
  });

  factory VideoFilter.brightness(double value) => VideoFilter(
        name: 'brightness',
        parameters: {'brightness': value},
      );

  factory VideoFilter.contrast(double value) => VideoFilter(
        name: 'contrast',
        parameters: {'contrast': value},
      );

  factory VideoFilter.saturation(double value) => VideoFilter(
        name: 'saturation',
        parameters: {'saturation': value},
      );

  factory VideoFilter.grayscale() => const VideoFilter(
        name: 'grayscale',
        parameters: {},
      );

  factory VideoFilter.sepia() => const VideoFilter(
        name: 'sepia',
        parameters: {},
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'parameters': parameters,
      };

  factory VideoFilter.fromJson(Map<String, dynamic> json) => VideoFilter(
        name: json['name'] as String,
        parameters: Map<String, double>.from(json['parameters'] as Map),
      );

  /// Generate FFmpeg filter string
  String toFFmpegFilter() {
    switch (name) {
      case 'brightness':
        return 'eq=brightness=${parameters['brightness']! - 1.0}';
      case 'contrast':
        return 'eq=contrast=${parameters['contrast']}';
      case 'saturation':
        return 'eq=saturation=${parameters['saturation']}';
      case 'grayscale':
        return 'colorchannelmixer=.3:.4:.3:0:.3:.4:.3:0:.3:.4:.3';
      case 'sepia':
        return 'colorchannelmixer=.393:.769:.189:0:.349:.686:.168:0:.272:.534:.131';
      default:
        return '';
    }
  }
}

/// Represents an audio track with volume and fade settings
class AudioTrack {
  final String id;
  final String filePath;
  final double volume; // 0.0 to 1.0
  final double fadeInDuration; // in seconds
  final double fadeOutDuration; // in seconds
  final double startOffset; // in seconds from clip start
  final double duration; // in seconds

  AudioTrack({
    String? id,
    required this.filePath,
    this.volume = 1.0,
    this.fadeInDuration = 0.0,
    this.fadeOutDuration = 0.0,
    this.startOffset = 0.0,
    required this.duration,
  }) : id = id ?? const Uuid().v4();

  Map<String, dynamic> toJson() => {
        'id': id,
        'filePath': filePath,
        'volume': volume,
        'fadeInDuration': fadeInDuration,
        'fadeOutDuration': fadeOutDuration,
        'startOffset': startOffset,
        'duration': duration,
      };

  factory AudioTrack.fromJson(Map<String, dynamic> json) => AudioTrack(
        id: json['id'] as String,
        filePath: json['filePath'] as String,
        volume: (json['volume'] as num).toDouble(),
        fadeInDuration: (json['fadeInDuration'] as num).toDouble(),
        fadeOutDuration: (json['fadeOutDuration'] as num).toDouble(),
        startOffset: (json['startOffset'] as num).toDouble(),
        duration: (json['duration'] as num).toDouble(),
      );

  AudioTrack copyWith({
    String? filePath,
    double? volume,
    double? fadeInDuration,
    double? fadeOutDuration,
    double? startOffset,
    double? duration,
  }) =>
      AudioTrack(
        id: id,
        filePath: filePath ?? this.filePath,
        volume: volume ?? this.volume,
        fadeInDuration: fadeInDuration ?? this.fadeInDuration,
        fadeOutDuration: fadeOutDuration ?? this.fadeOutDuration,
        startOffset: startOffset ?? this.startOffset,
        duration: duration ?? this.duration,
      );
}

/// Represents a video clip in the timeline
class VideoClip {
  final String id;
  final String filePath;
  final String thumbnailPath;
  final double duration; // Original duration in seconds
  final double trimStart; // Trim start time in seconds
  final double trimEnd; // Trim end time in seconds
  final double speed; // Playback speed (0.25x to 4x)
  final int width;
  final int height;
  final double cropX; // Crop offset X (0.0 to 1.0)
  final double cropY; // Crop offset Y (0.0 to 1.0)
  final double cropWidth; // Crop width (0.0 to 1.0)
  final double cropHeight; // Crop height (0.0 to 1.0)
  final int rotation; // Rotation in degrees (0, 90, 180, 270)
  final List<VideoFilter> filters;
  final List<AudioTrack> audioTracks;
  final bool muteOriginalAudio;
  final DateTime createdAt;
  final DateTime lastModified;

  VideoClip({
    String? id,
    required this.filePath,
    required this.thumbnailPath,
    required this.duration,
    this.trimStart = 0.0,
    double? trimEnd,
    this.speed = 1.0,
    required this.width,
    required this.height,
    this.cropX = 0.0,
    this.cropY = 0.0,
    this.cropWidth = 1.0,
    this.cropHeight = 1.0,
    this.rotation = 0,
    this.filters = const [],
    this.audioTracks = const [],
    this.muteOriginalAudio = false,
    DateTime? createdAt,
    DateTime? lastModified,
  })  : id = id ?? const Uuid().v4(),
        trimEnd = trimEnd ?? duration,
        createdAt = createdAt ?? DateTime.now(),
        lastModified = lastModified ?? DateTime.now();

  /// Get effective duration after trim and speed adjustment
  double get effectiveDuration => (trimEnd - trimStart) / speed;

  /// Get the actual crop rectangle in pixels
  Map<String, int> get cropRect => {
        'x': (cropX * width).round(),
        'y': (cropY * height).round(),
        'width': (cropWidth * width).round(),
        'height': (cropHeight * height).round(),
      };

  Map<String, dynamic> toJson() => {
        'id': id,
        'filePath': filePath,
        'thumbnailPath': thumbnailPath,
        'duration': duration,
        'trimStart': trimStart,
        'trimEnd': trimEnd,
        'speed': speed,
        'width': width,
        'height': height,
        'cropX': cropX,
        'cropY': cropY,
        'cropWidth': cropWidth,
        'cropHeight': cropHeight,
        'rotation': rotation,
        'filters': filters.map((f) => f.toJson()).toList(),
        'audioTracks': audioTracks.map((a) => a.toJson()).toList(),
        'muteOriginalAudio': muteOriginalAudio,
        'createdAt': createdAt.toIso8601String(),
        'lastModified': lastModified.toIso8601String(),
      };

  factory VideoClip.fromJson(Map<String, dynamic> json) => VideoClip(
        id: json['id'] as String,
        filePath: json['filePath'] as String,
        thumbnailPath: json['thumbnailPath'] as String,
        duration: (json['duration'] as num).toDouble(),
        trimStart: (json['trimStart'] as num).toDouble(),
        trimEnd: (json['trimEnd'] as num).toDouble(),
        speed: (json['speed'] as num).toDouble(),
        width: json['width'] as int,
        height: json['height'] as int,
        cropX: (json['cropX'] as num).toDouble(),
        cropY: (json['cropY'] as num).toDouble(),
        cropWidth: (json['cropWidth'] as num).toDouble(),
        cropHeight: (json['cropHeight'] as num).toDouble(),
        rotation: json['rotation'] as int,
        filters: (json['filters'] as List)
            .map((f) => VideoFilter.fromJson(f as Map<String, dynamic>))
            .toList(),
        audioTracks: (json['audioTracks'] as List)
            .map((a) => AudioTrack.fromJson(a as Map<String, dynamic>))
            .toList(),
        muteOriginalAudio: json['muteOriginalAudio'] as bool,
        createdAt: DateTime.parse(json['createdAt'] as String),
        lastModified: DateTime.parse(json['lastModified'] as String),
      );

  VideoClip copyWith({
    String? filePath,
    String? thumbnailPath,
    double? duration,
    double? trimStart,
    double? trimEnd,
    double? speed,
    int? width,
    int? height,
    double? cropX,
    double? cropY,
    double? cropWidth,
    double? cropHeight,
    int? rotation,
    List<VideoFilter>? filters,
    List<AudioTrack>? audioTracks,
    bool? muteOriginalAudio,
  }) =>
      VideoClip(
        id: id,
        filePath: filePath ?? this.filePath,
        thumbnailPath: thumbnailPath ?? this.thumbnailPath,
        duration: duration ?? this.duration,
        trimStart: trimStart ?? this.trimStart,
        trimEnd: trimEnd ?? this.trimEnd,
        speed: speed ?? this.speed,
        width: width ?? this.width,
        height: height ?? this.height,
        cropX: cropX ?? this.cropX,
        cropY: cropY ?? this.cropY,
        cropWidth: cropWidth ?? this.cropWidth,
        cropHeight: cropHeight ?? this.cropHeight,
        rotation: rotation ?? this.rotation,
        filters: filters ?? this.filters,
        audioTracks: audioTracks ?? this.audioTracks,
        muteOriginalAudio: muteOriginalAudio ?? this.muteOriginalAudio,
        createdAt: createdAt,
        lastModified: DateTime.now(),
      );
}