# QCrea8 Video Editor - Complete Flutter Implementation

A professional-grade mobile video editor built with Flutter, featuring timeline-based editing, real-time preview, and powerful export capabilities using FFmpeg.

## Features

### ✅ Core Functionality (Implemented)
- **Project Management**: Create, save, load, and delete video projects
- **Video Import**: Import multiple video files with permission handling
- **Timeline Editing**: Drag-and-drop reordering with zoom controls
- **Real-time Preview**: Video playback with position scrubbing
- **Trim & Cut**: Precise millisecond-level video trimming
- **FFmpeg Integration**: Complete command generation for all operations

### 🔄 Advanced Features (In Progress)
- **Filters & Effects**: Brightness, contrast, saturation, grayscale, sepia
- **Crop & Rotate**: Visual cropping and 90° rotation controls
- **Speed Control**: 0.25x to 4x playback speed adjustment
- **Audio Mixing**: Background music, volume control, fade effects
- **Export Pipeline**: Multiple quality presets with progress tracking

### 📱 Platform Support
- **Android**: Full support with modern permissions (API 33+)
- **iOS**: Basic support (requires Info.plist configuration)

## Architecture

```
lib/
├── main.dart                 # App entry point with providers
├── models/
│   ├── project.dart         # Project and export settings models
│   └── clip.dart           # Video clip and filter models
├── services/
│   ├── ffmpeg_service.dart  # Complete FFmpeg command generation
│   └── media_service.dart   # File operations and project persistence
├── providers/
│   └── project_provider.dart # State management with undo/redo
├── screens/
│   ├── home_screen.dart     # Project list and creation
│   ├── editor_screen.dart   # Main timeline editor
│   ├── trim_screen.dart     # Trim controls
│   ├── filter_screen.dart   # Video filters
│   ├── audio_screen.dart    # Audio mixing
│   └── export_screen.dart   # Export with progress
└── widgets/
    ├── timeline_widget.dart  # Advanced timeline with drag-drop
    ├── video_player_widget.dart # Preview player
    └── toolbar_widget.dart  # Editing tools
```

## Dependencies

### Core
- `flutter: sdk` - Flutter framework
- `provider: ^6.1.2` - State management

### Video Processing
- `ffmpeg_kit_flutter_full: ^6.0.3` - FFmpeg integration (full build)
- `video_player: ^2.9.1` - Video playback for preview

### File & Permissions
- `file_picker: ^8.1.2` - Video/audio file selection
- `permission_handler: ^11.3.1` - Runtime permissions
- `path_provider: ^2.1.4` - App directories
- `share_plus: ^10.0.2` - Share exported videos

### UI & Utils
- `reorderables: ^0.6.0` - Drag-and-drop timeline
- `uuid: ^4.5.1` - Unique IDs
- `intl: ^0.19.0` - Date formatting
- `image: ^4.2.0` - Thumbnail processing

## FFmpeg Commands Reference

### Core Operations

**Extract Thumbnail:**
```bash
ffmpeg -ss 00:00:01 -i input.mp4 -frames:v 1 -q:v 2 -f image2 output.jpg
```

**Trim Video (Fast Copy):**
```bash
ffmpeg -ss 10.5 -to 30.2 -i input.mp4 -c copy -avoid_negative_ts make_zero output.mp4
```

**Trim Video (Re-encode):**
```bash
ffmpeg -ss 10.5 -to 30.2 -i input.mp4 -c:v libx264 -preset medium -crf 23 -c:a aac output.mp4
```

### Concatenation

**Method 1: Demuxer (Fast, same codecs):**
```bash
# Create filelist.txt:
file 'clip1.mp4'
file 'clip2.mp4'

ffmpeg -f concat -safe 0 -i filelist.txt -c copy output.mp4
```

**Method 2: Filter (Compatible, mixed codecs):**
```bash
ffmpeg -i clip1.mp4 -i clip2.mp4 -filter_complex "[0:v][0:a][1:v][1:a]concat=n=2:v=1:a=1[outv][outa]" -map "[outv]" -map "[outa]" -c:v libx264 -preset medium -crf 23 -c:a aac output.mp4
```

### Filters & Effects

**Color Adjustments:**
```bash
ffmpeg -i input.mp4 -vf "eq=brightness=0.06:contrast=1.2:saturation=1.1" -c:a copy output.mp4
```

**Grayscale:**
```bash
ffmpeg -i input.mp4 -vf "colorchannelmixer=.3:.4:.3:0:.3:.4:.3:0:.3:.4:.3" -c:a copy output.mp4
```

**Sepia:**
```bash
ffmpeg -i input.mp4 -vf "colorchannelmixer=.393:.769:.189:0:.349:.686:.168:0:.272:.534:.131" -c:a copy output.mp4
```

### Crop & Rotate

**Crop:**
```bash
ffmpeg -i input.mp4 -vf "crop=1280:720:320:180" -c:a copy output.mp4
```

**Rotate (90° clockwise):**
```bash
ffmpeg -i input.mp4 -vf "transpose=1" -c:a copy output.mp4
```

**Rotate (180°):**
```bash
ffmpeg -i input.mp4 -vf "transpose=2,transpose=2" -c:a copy output.mp4
```

### Speed Control

**Video Speed (2x):**
```bash
ffmpeg -i input.mp4 -vf "setpts=0.5*PTS" -af "atempo=2.0" -c:v libx264 -preset medium -crf 23 -c:a aac output.mp4
```

**Video Speed (0.5x):**
```bash
ffmpeg -i input.mp4 -vf "setpts=2*PTS" -af "atempo=0.5" -c:v libx264 -preset medium -crf 23 -c:a aac output.mp4
```

**Audio Speed (>2x requires chaining):**
```bash
ffmpeg -i input.mp4 -vf "setpts=0.25*PTS" -af "atempo=2.0,atempo=2.0" -c:v libx264 -preset medium -crf 23 -c:a aac output.mp4
```

### Audio Operations

**Add Background Music (Mix):**
```bash
ffmpeg -i video.mp4 -i music.mp3 -filter_complex "[0:a]volume=1.0[a0];[1:a]volume=0.5[a1];[a0][a1]amix=inputs=2:duration=first" -c:v copy -c:a aac output.mp4
```

**Replace Audio:**
```bash
ffmpeg -i video.mp4 -i music.mp3 -c:v copy -c:a aac -map 0:v:0 -map 1:a:0 -shortest output.mp4
```

**Add Fade Effects:**
```bash
ffmpeg -i input.mp4 -af "afade=in:st=0:d=2,afade=out:st=28:d=2" -c:v copy -c:a aac output.mp4
```

## Build Instructions

### Prerequisites
1. **Flutter SDK**: 3.16.0 or later
2. **Android Studio**: Latest stable version
3. **Xcode**: 15.0+ (for iOS)
4. **Android SDK**: API 33+ recommended

### Setup

1. **Clone and install dependencies:**
```bash
git clone <repository-url>
cd qcrea8
flutter pub get
```

2. **Android Setup:**
```bash
# The AndroidManifest.xml is already configured with:
# - Video/Audio/Photos permissions
# - External storage permissions
# - Hardware requirements

# Build for Android:
flutter build apk --release
# OR for development:
flutter run
```

3. **iOS Setup (if needed):**
Add to `ios/Runner/Info.plist`:
```xml
<key>NSPhotoLibraryUsageDescription</key>
<string>This app needs access to photos to import videos for editing</string>
<key>NSCameraUsageDescription</key>
<string>This app needs camera access to record videos</string>
<key>NSMicrophoneUsageDescription</key>
<string>This app needs microphone access to record audio</string>
```

### Platform-Specific Notes

#### Android
- **Permissions**: Automatically handles Android 13+ (API 33) scoped storage
- **Storage**: Uses MediaStore for gallery access, supports external storage
- **FFmpeg**: Full build includes all codecs and filters
- **Performance**: Hardware acceleration enabled in manifest

#### iOS
- **Permissions**: Requires manual Info.plist configuration
- **Storage**: Uses iOS Photos framework via share_plus
- **FFmpeg**: Requires device testing for codec support
- **Performance**: Metal rendering for optimal performance

## Testing

### Unit Tests
```bash
flutter test
```

### Widget Tests
```bash
flutter test test/widget_test.dart
```

### Device Testing
```bash
# Android
flutter run --device-id <android-device-id>

# iOS (requires Mac)
flutter run --device-id <ios-device-id>
```

## Export Quality Presets

### 480p (Fast)
- Resolution: 854x480
- Bitrate: 1000k
- CRF: 28
- Preset: fast

### 720p (Balanced) - Default
- Resolution: 1280x720
- Bitrate: 2500k
- CRF: 23
- Preset: medium

### 1080p (High Quality)
- Resolution: 1920x1080
- Bitrate: 5000k
- CRF: 20
- Preset: slow

## Performance Considerations

### Memory Management
- **Thumbnails**: Generated and cached locally
- **Temp Files**: Automatic cleanup after operations
- **Large Videos**: Streaming processing, no full load

### Storage Requirements
- **Working Space**: 2-3x final video size during export
- **Cache**: Thumbnails and temp files (~50MB typical)
- **Projects**: JSON files, minimal storage

### Battery Optimization
- **Background Processing**: FFmpeg operations continue if app backgrounded
- **Low Power Mode**: Available for slower but cooler exports
- **Progress Tracking**: Real-time feedback with cancel support

## Troubleshooting

### Common Issues

**Build Errors:**
```bash
# Clean and rebuild
flutter clean
flutter pub get
flutter run
```

**Permission Errors:**
- Ensure AndroidManifest.xml permissions are correct
- Test permissions on Android 13+ device
- Check iOS Info.plist entries

**FFmpeg Errors:**
- Verify input file format support
- Check available storage space
- Monitor device temperature during long exports

**Performance Issues:**
- Use appropriate export quality preset
- Close other apps during export
- Ensure device has adequate storage

### Debug Commands

**Check FFmpeg Build:**
```dart
// In your app, add debug info:
FFmpegKit.listExecutions().then((sessions) {
  print('Active sessions: ${sessions.length}');
});
```

**Monitor Storage:**
```dart
final mediaService = MediaService();
final availableBytes = await mediaService.getAvailableStorageBytes();
print('Available storage: ${availableBytes ~/ (1024 * 1024)} MB');
```

## Known Limitations

### Current Version
- **iOS Export**: Limited by device codec support
- **Audio Editing**: Basic volume/fade controls only
- **Transitions**: Not yet implemented
- **Text Overlay**: Not yet implemented

### Technical Constraints
- **Max Resolution**: Limited by device capabilities
- **File Size**: Large files (>4GB) may cause memory issues
- **Concurrent Exports**: One export at a time recommended
- **Format Support**: MP4/H.264 primary, limited codec variety

## Roadmap

### v1.1 (Next Release)
- [ ] Advanced audio editing with waveform display
- [ ] Text overlays with custom fonts
- [ ] Video transitions (fade, wipe, etc.)
- [ ] Green screen/chroma key

### v1.2 (Future)
- [ ] Multi-track timeline
- [ ] Keyframe animation
- [ ] Advanced color grading
- [ ] Cloud project sync

## Contributing

1. Fork the repository
2. Create a feature branch: `git checkout -b feature-name`
3. Commit changes: `git commit -am 'Add feature'`
4. Push to branch: `git push origin feature-name`
5. Submit a Pull Request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

- **GitHub Issues**: Bug reports and feature requests
- **Documentation**: This README and inline code comments
- **FFmpeg Documentation**: https://ffmpeg.org/documentation.html

---

**Built with Flutter 💙 | Powered by FFmpeg ⚡**