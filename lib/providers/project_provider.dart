import 'package:flutter/foundation.dart';
import '../models/project.dart';
import '../models/clip.dart';
import '../services/media_service.dart';

/// Provider for managing video project state
class ProjectProvider extends ChangeNotifier {
  VideoProject? _currentProject;
  bool _isLoading = false;
  String? _error;

  final MediaService _mediaService = MediaService();

  // Undo/Redo functionality
  final List<VideoProject> _history = [];
  int _historyIndex = -1;
  final int _maxHistorySize = 50;

  // Getters
  VideoProject? get currentProject => _currentProject;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get hasProject => _currentProject != null;
  bool get canUndo => _historyIndex > 0;
  bool get canRedo => _historyIndex < _history.length - 1;

  // History management
  void _saveToHistory() {
    if (_currentProject == null) return;

    // Remove any history after current index (when undoing then making new changes)
    if (_historyIndex < _history.length - 1) {
      _history.removeRange(_historyIndex + 1, _history.length);
    }

    // Add current state to history
    _history.add(_currentProject!.copyWith());
    _historyIndex = _history.length - 1;

    // Limit history size
    if (_history.length > _maxHistorySize) {
      _history.removeAt(0);
      _historyIndex--;
    }
  }

  void undo() {
    if (!canUndo) return;

    _historyIndex--;
    _currentProject = _history[_historyIndex].copyWith();
    notifyListeners();
  }

  void redo() {
    if (!canRedo) return;

    _historyIndex++;
    _currentProject = _history[_historyIndex].copyWith();
    notifyListeners();
  }

  // Project operations
  void createNewProject(String projectName) {
    _currentProject = VideoProject(name: projectName);
    _error = null;
    _saveToHistory();
    notifyListeners();
    // Auto-save new project
    _autoSaveProject();
  }

  Future<void> loadProject(String projectId) async {
    _setLoading(true);
    try {
      // Ensure MediaService is initialized
      await _mediaService.initialize();

      final project = await _mediaService.loadProject(projectId);
      if (project != null) {
        _currentProject = project;
        _error = null;
        print('Project loaded successfully: ${project.name}');
      } else {
        _error = 'Failed to load project';
      }
    } catch (e) {
      _error = 'Error loading project: $e';
      print('Error loading project: $e');
    } finally {
      _setLoading(false);
    }
  }

  Future<void> saveProject() async {
    if (_currentProject == null) return;

    _setLoading(true);
    try {
      final success = await _mediaService.saveProject(_currentProject!);
      if (!success) {
        _error = 'Failed to save project';
      } else {
        _error = null;
      }
    } catch (e) {
      _error = 'Error saving project: $e';
    } finally {
      _setLoading(false);
    }
  }

  void updateProjectName(String newName) {
    if (_currentProject == null) return;
    _currentProject = _currentProject!.copyWith(name: newName);
    notifyListeners();
  }

  // Clip operations
  void addClip(VideoClip clip) {
    if (_currentProject == null) return;

    _currentProject = _currentProject!.addClip(clip);
    _saveToHistory();
    notifyListeners();
    // Auto-save after adding clip
    _autoSaveProject();
  }

  void removeClip(String clipId) {
    if (_currentProject == null) return;

    _currentProject = _currentProject!.removeClip(clipId);
    _saveToHistory();
    notifyListeners();
    // Auto-save after removing clip
    _autoSaveProject();
  }

  void updateClip(VideoClip updatedClip) {
    if (_currentProject == null) return;

    _currentProject = _currentProject!.updateClip(updatedClip);
    _saveToHistory();
    notifyListeners();
    // Auto-save after updating clip
    _autoSaveProject();
  }

  void reorderClips(int oldIndex, int newIndex) {
    if (_currentProject == null) return;

    _currentProject = _currentProject!.reorderClips(oldIndex, newIndex);
    _saveToHistory();
    notifyListeners();
    // Auto-save after reordering
    _autoSaveProject();
  }

  // Clip editing operations
  void trimClip(String clipId, double startTime, double endTime) {
    if (_currentProject == null) return;

    final clip = _currentProject!.clips.firstWhere((c) => c.id == clipId);
    final updatedClip = clip.copyWith(
      trimStart: startTime,
      trimEnd: endTime,
    );

    updateClip(updatedClip);
  }

  void splitClip(String clipId, double splitTime) {
    if (_currentProject == null) return;

    final originalClip = _currentProject!.clips.firstWhere((c) => c.id == clipId);
    final clipIndex = _currentProject!.clips.indexOf(originalClip);

    // Create first part (before split)
    final firstClip = originalClip.copyWith(
      trimEnd: originalClip.trimStart + splitTime,
    );

    // Create second part (after split)
    final secondClip = originalClip.copyWith(
      trimStart: originalClip.trimStart + splitTime,
    );

    // Remove original clip
    removeClip(clipId);

    // Add new clips at the same position
    final clips = List<VideoClip>.from(_currentProject!.clips);
    clips.insert(clipIndex, firstClip);
    clips.insert(clipIndex + 1, secondClip);

    _currentProject = _currentProject!.copyWith(clips: clips);
    notifyListeners();
  }

  void setClipSpeed(String clipId, double speed) {
    if (_currentProject == null) return;

    final clip = _currentProject!.clips.firstWhere((c) => c.id == clipId);
    final updatedClip = clip.copyWith(speed: speed);

    updateClip(updatedClip);
  }

  void cropClip(String clipId, double x, double y, double width, double height) {
    if (_currentProject == null) return;

    final clip = _currentProject!.clips.firstWhere((c) => c.id == clipId);
    final updatedClip = clip.copyWith(
      cropX: x,
      cropY: y,
      cropWidth: width,
      cropHeight: height,
    );

    updateClip(updatedClip);
  }

  void rotateClip(String clipId, int rotation) {
    if (_currentProject == null) return;

    final clip = _currentProject!.clips.firstWhere((c) => c.id == clipId);
    final updatedClip = clip.copyWith(rotation: rotation);

    updateClip(updatedClip);
  }

  void addFilterToClip(String clipId, VideoFilter filter) {
    if (_currentProject == null) return;

    final clip = _currentProject!.clips.firstWhere((c) => c.id == clipId);
    final updatedFilters = List<VideoFilter>.from(clip.filters)..add(filter);
    final updatedClip = clip.copyWith(filters: updatedFilters);

    updateClip(updatedClip);
  }

  void removeFilterFromClip(String clipId, int filterIndex) {
    if (_currentProject == null) return;

    final clip = _currentProject!.clips.firstWhere((c) => c.id == clipId);
    final updatedFilters = List<VideoFilter>.from(clip.filters)..removeAt(filterIndex);
    final updatedClip = clip.copyWith(filters: updatedFilters);

    updateClip(updatedClip);
  }

  void updateClipFilter(String clipId, int filterIndex, VideoFilter newFilter) {
    if (_currentProject == null) return;

    final clip = _currentProject!.clips.firstWhere((c) => c.id == clipId);
    final updatedFilters = List<VideoFilter>.from(clip.filters);
    updatedFilters[filterIndex] = newFilter;
    final updatedClip = clip.copyWith(filters: updatedFilters);

    updateClip(updatedClip);
  }

  void addAudioTrackToClip(String clipId, AudioTrack audioTrack) {
    if (_currentProject == null) return;

    final clip = _currentProject!.clips.firstWhere((c) => c.id == clipId);
    final updatedAudioTracks = List<AudioTrack>.from(clip.audioTracks)..add(audioTrack);
    final updatedClip = clip.copyWith(audioTracks: updatedAudioTracks);

    updateClip(updatedClip);
  }

  void removeAudioTrackFromClip(String clipId, String audioTrackId) {
    if (_currentProject == null) return;

    final clip = _currentProject!.clips.firstWhere((c) => c.id == clipId);
    final updatedAudioTracks = clip.audioTracks.where((a) => a.id != audioTrackId).toList();
    final updatedClip = clip.copyWith(audioTracks: updatedAudioTracks);

    updateClip(updatedClip);
  }

  void muteClipAudio(String clipId, bool mute) {
    if (_currentProject == null) return;

    final clip = _currentProject!.clips.firstWhere((c) => c.id == clipId);
    final updatedClip = clip.copyWith(muteOriginalAudio: mute);

    updateClip(updatedClip);
  }

  // Export settings
  void updateExportSettings(ExportSettings settings) {
    if (_currentProject == null) return;

    _currentProject = _currentProject!.copyWith(exportSettings: settings);
    notifyListeners();
  }



  // Utility methods
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  void closeProject() {
    _currentProject = null;
    _error = null;
    notifyListeners();
  }

  // Auto-save project in background
  void _autoSaveProject() {
    if (_currentProject == null) return;

    // Save asynchronously without blocking UI
    saveProject().catchError((error) {
      print('Auto-save failed: $error');
      // Don't show error to user for auto-save failures
    });
  }

  @override
  void dispose() {
    super.dispose();
  }
}