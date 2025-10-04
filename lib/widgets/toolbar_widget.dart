import 'package:flutter/material.dart';

class ToolbarWidget extends StatelessWidget {
  final bool canUndo;
  final bool canRedo;
  final bool hasSelectedClip;
  final Function(String) onAction;

  const ToolbarWidget({
    super.key,
    required this.canUndo,
    required this.canRedo,
    required this.hasSelectedClip,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 80,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          top: BorderSide(
            color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.3),
          ),
        ),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _buildToolButton(
              context,
              icon: Icons.undo,
              label: 'Undo',
              enabled: canUndo,
              onPressed: () => onAction('undo'),
            ),
            _buildToolButton(
              context,
              icon: Icons.redo,
              label: 'Redo',
              enabled: canRedo,
              onPressed: () => onAction('redo'),
            ),
            _buildVerticalDivider(context),
            _buildToolButton(
              context,
              icon: Icons.content_cut,
              label: 'Trim',
              enabled: hasSelectedClip,
              onPressed: () => onAction('trim'),
            ),
            _buildToolButton(
              context,
              icon: Icons.crop,
              label: 'Crop',
              enabled: hasSelectedClip,
              onPressed: () => onAction('crop'),
            ),
            _buildToolButton(
              context,
              icon: Icons.speed,
              label: 'Speed',
              enabled: hasSelectedClip,
              onPressed: () => onAction('speed'),
            ),
            _buildVerticalDivider(context),
            _buildToolButton(
              context,
              icon: Icons.audiotrack,
              label: 'Audio',
              enabled: true,
              onPressed: () => onAction('audio'),
            ),
            _buildToolButton(
              context,
              icon: Icons.tune,
              label: 'Filters',
              enabled: hasSelectedClip,
              onPressed: () => onAction('filters'),
            ),
            _buildVerticalDivider(context),
            _buildToolButton(
              context,
              icon: Icons.ios_share,
              label: 'Export',
              enabled: true,
              primary: true,
              onPressed: () => onAction('export'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildToolButton(
    BuildContext context, {
    required IconData icon,
    required String label,
    required bool enabled,
    required VoidCallback onPressed,
    bool primary = false,
  }) {
    return Opacity(
      opacity: enabled ? 1.0 : 0.5,
      child: InkWell(
        onTap: enabled ? onPressed : null,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: primary
                        ? Theme.of(context).colorScheme.primary
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(6),
                    border: primary
                        ? null
                        : Border.all(
                            color: enabled
                                ? Theme.of(context).colorScheme.outline
                                : Theme.of(context).colorScheme.outline.withValues(alpha: 0.3),
                          ),
                  ),
                  child: Icon(
                    icon,
                    size: 18,
                    color: primary
                        ? Colors.white
                        : (enabled ? Colors.white70 : Colors.white38),
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Flexible(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: enabled ? Colors.white70 : Colors.white38,
                    fontSize: 9,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVerticalDivider(BuildContext context) {
    return Container(
      width: 1,
      height: 40,
      color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.3),
      margin: const EdgeInsets.symmetric(horizontal: 4),
    );
  }
}