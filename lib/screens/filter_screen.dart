import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/project_provider.dart';
import '../models/clip.dart';

class FilterScreen extends StatefulWidget {
  final String clipId;

  const FilterScreen({super.key, required this.clipId});

  @override
  State<FilterScreen> createState() => _FilterScreenState();
}

class _FilterScreenState extends State<FilterScreen> {
  VideoClip? _clip;
  Map<String, double> _filterValues = {};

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
        _initializeFilterValues();
      });
    }
  }

  void _initializeFilterValues() {
    if (_clip == null) return;

    _filterValues = {
      'brightness': 1.0,
      'contrast': 1.0,
      'saturation': 1.0,
    };

    // Load existing filter values
    for (final filter in _clip!.filters) {
      if (filter.parameters.isNotEmpty) {
        final key = filter.parameters.keys.first;
        _filterValues[key] = filter.parameters[key]!;
      }
    }
  }

  void _updateFilter(String filterType, double value) {
    setState(() {
      _filterValues[filterType] = value;
    });

    if (_clip != null) {
      final projectProvider = context.read<ProjectProvider>();

      // Remove existing filter of the same type
      final updatedFilters = _clip!.filters
          .where((f) => f.name != filterType)
          .toList();

      // Add new filter if value is not default
      if (_isSignificantValue(filterType, value)) {
        VideoFilter newFilter;
        switch (filterType) {
          case 'brightness':
            newFilter = VideoFilter.brightness(value);
            break;
          case 'contrast':
            newFilter = VideoFilter.contrast(value);
            break;
          case 'saturation':
            newFilter = VideoFilter.saturation(value);
            break;
          default:
            return;
        }
        updatedFilters.add(newFilter);
      }

      final updatedClip = _clip!.copyWith(filters: updatedFilters);
      projectProvider.updateClip(updatedClip);
      setState(() {
        _clip = updatedClip;
      });
    }
  }

  bool _isSignificantValue(String filterType, double value) {
    switch (filterType) {
      case 'brightness':
      case 'contrast':
      case 'saturation':
        return (value - 1.0).abs() > 0.01;
      default:
        return false;
    }
  }

  void _addSpecialFilter(String filterType) {
    if (_clip != null) {
      final projectProvider = context.read<ProjectProvider>();

      VideoFilter newFilter;
      switch (filterType) {
        case 'grayscale':
          newFilter = VideoFilter.grayscale();
          break;
        case 'sepia':
          newFilter = VideoFilter.sepia();
          break;
        default:
          return;
      }

      // Remove existing special filters
      final updatedFilters = _clip!.filters
          .where((f) => f.name != 'grayscale' && f.name != 'sepia')
          .toList();

      updatedFilters.add(newFilter);

      final updatedClip = _clip!.copyWith(filters: updatedFilters);
      projectProvider.updateClip(updatedClip);
      setState(() {
        _clip = updatedClip;
      });
    }
  }

  void _removeAllFilters() {
    if (_clip != null) {
      final projectProvider = context.read<ProjectProvider>();
      final updatedClip = _clip!.copyWith(filters: []);
      projectProvider.updateClip(updatedClip);

      setState(() {
        _clip = updatedClip;
        _initializeFilterValues();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_clip == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Filters')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Filters'),
        actions: [
          TextButton(
            onPressed: _removeAllFilters,
            child: const Text('Reset All'),
          ),
        ],
      ),
      body: Column(
        children: [
          // Video preview
          Expanded(
            flex: 2,
            child: Container(
              color: Colors.black,
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.video_library,
                      size: 80,
                      color: Colors.white.withValues(alpha: 0.7),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Filter Preview',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: Colors.white70,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (_clip!.filters.isNotEmpty)
                      Text(
                        '${_clip!.filters.length} filter(s) applied',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Colors.white54,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),

          // Filter controls
          Expanded(
            flex: 3,
            child: Container(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Adjust Filters',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),

                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        children: [
                          // Brightness
                          _buildSliderControl(
                            'Brightness',
                            Icons.brightness_6,
                            _filterValues['brightness']!,
                            0.0,
                            2.0,
                            (value) => _updateFilter('brightness', value),
                          ),

                          // Contrast
                          _buildSliderControl(
                            'Contrast',
                            Icons.contrast,
                            _filterValues['contrast']!,
                            0.0,
                            2.0,
                            (value) => _updateFilter('contrast', value),
                          ),

                          // Saturation
                          _buildSliderControl(
                            'Saturation',
                            Icons.color_lens,
                            _filterValues['saturation']!,
                            0.0,
                            2.0,
                            (value) => _updateFilter('saturation', value),
                          ),

                          const SizedBox(height: 24),

                          // Special filters
                          Text(
                            'Special Effects',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 16),

                          Row(
                            children: [
                              Expanded(
                                child: _buildFilterButton(
                                  'Grayscale',
                                  Icons.filter_b_and_w,
                                  _hasFilter('grayscale'),
                                  () => _addSpecialFilter('grayscale'),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: _buildFilterButton(
                                  'Sepia',
                                  Icons.filter_vintage,
                                  _hasFilter('sepia'),
                                  () => _addSpecialFilter('sepia'),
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
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSliderControl(
    String label,
    IconData icon,
    double value,
    double min,
    double max,
    ValueChanged<double> onChanged,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20),
              const SizedBox(width: 8),
              Text(label),
              const Spacer(),
              Text(
                value.toStringAsFixed(2),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
          Slider(
            value: value,
            min: min,
            max: max,
            divisions: 100,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Widget _buildFilterButton(
    String label,
    IconData icon,
    bool isActive,
    VoidCallback onPressed,
  ) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        backgroundColor: isActive
            ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.2)
            : null,
        foregroundColor: isActive
            ? Theme.of(context).colorScheme.primary
            : null,
      ),
    );
  }

  bool _hasFilter(String filterName) {
    return _clip?.filters.any((filter) => filter.name == filterName) ?? false;
  }
}