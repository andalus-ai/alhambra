import 'package:flutter/material.dart';

import '../services/gantt_branch_focus_preview_service.dart';
import '../services/gantt_dependency_service.dart';
import '../services/gantt_schedule_health_service.dart';

class GanttBranchAttentionSection extends StatelessWidget {
  const GanttBranchAttentionSection({
    required this.preview,
    required this.isExpanded,
    required this.isDependencyFocused,
    required this.onToggleAttentionItems,
    required this.onToggleDependencyFocus,
    required this.onTaskSelected,
    super.key,
  });

  static const showAllAttentionButtonKey = ValueKey(
    'gantt-branch-focus-preview-show-all-attention-button',
  );
  static const showLessAttentionButtonKey = ValueKey(
    'gantt-branch-focus-preview-show-less-attention-button',
  );
  static const dependencyFocusButtonKey = ValueKey(
    'gantt-branch-focus-preview-dependency-focus-button',
  );

  static Key attentionItemKey(String taskId) {
    return ValueKey('gantt-branch-focus-preview-attention-$taskId');
  }

  final GanttBranchFocusPreview preview;
  final bool isExpanded;
  final bool isDependencyFocused;
  final VoidCallback? onToggleAttentionItems;
  final VoidCallback? onToggleDependencyFocus;
  final ValueChanged<String>? onTaskSelected;

  @override
  Widget build(BuildContext context) {
    if (preview.items.isEmpty) return const SizedBox.shrink();

    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Branch Attention',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: colorScheme.onSurface,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            _GanttStatusPill(
              label:
                  isExpanded
                      ? 'All ${preview.items.length}'
                      : preview.items.length == 1
                      ? 'Top 1'
                      : 'Top ${preview.items.length}',
              icon: Icons.filter_list_rounded,
              color: colorScheme.onSurfaceVariant,
              maxWidth: 100,
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (preview.hasDependencySummary) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (preview.dependencyAlertCount > 0)
                _GanttStatusPill(
                  label: preview.dependencyAlertCountLabel,
                  icon: Icons.report_problem_outlined,
                  color: GanttDependencyHealth.blocked.color(colorScheme),
                  maxWidth: 180,
                ),
              if (preview.waitingDependencyCount > 0)
                _GanttStatusPill(
                  label: preview.waitingDependencyCountLabel,
                  icon: Icons.pending_actions_outlined,
                  color: GanttDependencyHealth.waiting.color(colorScheme),
                  maxWidth: 150,
                ),
              if (onToggleDependencyFocus != null)
                Tooltip(
                  message:
                      isDependencyFocused
                          ? 'Show all branch attention items'
                          : 'Show only dependency attention items',
                  child: _GanttActionButton(
                    key: dependencyFocusButtonKey,
                    label:
                        isDependencyFocused
                            ? 'All Attention'
                            : 'Dependency Focus',
                    icon:
                        isDependencyFocused
                            ? Icons.filter_alt_off_outlined
                            : Icons.link_rounded,
                    compact: true,
                    height: 32,
                                        onPressed: onToggleDependencyFocus,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
        ],
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final item in preview.items) ...[
              _BranchAttentionTaskRow(
                item: item,
                onTaskSelected:
                    onTaskSelected == null
                        ? null
                        : () => onTaskSelected!(item.taskId),
              ),
              if (item != preview.items.last) const SizedBox(height: 6),
            ],
          ],
        ),
        if (preview.hasHiddenItems) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _GanttStatusPill(
                label: preview.hiddenItemCountLabel,
                icon: Icons.more_horiz_rounded,
                color: colorScheme.onSurfaceVariant,
                maxWidth: 180,
              ),
              if (onToggleAttentionItems != null)
                Tooltip(
                  message:
                      isExpanded
                          ? 'Collapse branch attention list'
                          : 'Show every branch attention item',
                  child: _GanttActionButton(
                    key:
                        isExpanded
                            ? showLessAttentionButtonKey
                            : showAllAttentionButtonKey,
                    label: isExpanded ? 'Show Less' : 'Show All',
                    icon:
                        isExpanded
                            ? Icons.expand_less_rounded
                            : Icons.expand_more_rounded,
                    compact: true,
                    height: 32,
                                        onPressed: onToggleAttentionItems,
                  ),
                ),
            ],
          ),
        ] else if (isExpanded && onToggleAttentionItems != null) ...[
          const SizedBox(height: 8),
          Tooltip(
            message: 'Collapse branch attention list',
            child: _GanttActionButton(
              key: showLessAttentionButtonKey,
              label: 'Show Less',
              icon: Icons.expand_less_rounded,
              compact: true,
              height: 32,
                            onPressed: onToggleAttentionItems,
            ),
          ),
        ],
      ],
    );
  }
}

class _BranchAttentionTaskRow extends StatelessWidget {
  const _BranchAttentionTaskRow({
    required this.item,
    required this.onTaskSelected,
  });

  final GanttBranchFocusPreviewItem item;
  final VoidCallback? onTaskSelected;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final healthColor = item.health.color(colorScheme);
    final dependencyColor = item.dependencyHealth.color(colorScheme);

    final row = _GanttInfoRow(
      key: GanttBranchAttentionSection.attentionItemKey(item.taskId),
      title: item.title,
      icon: item.health.icon,
            contained: true,
      padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
      iconBoxSize: 30,
      iconSize: 16,
      iconGap: 9,
      iconBackgroundColor: healthColor.withValues(alpha: 0.12),
      iconForegroundColor: healthColor,
      backgroundColor: colorScheme.surface.withValues(alpha: 0.76),
      borderColor: colorScheme.outlineVariant.withValues(alpha: 0.72),
      titleStyle: Theme.of(context).textTheme.bodySmall?.copyWith(
        color: colorScheme.onSurface,
        fontWeight: FontWeight.w900,
      ),
      subtitle:
          item.hasDependencyAttention
              ? '${item.scheduleDetail} - ${item.dependencyDetail}'
              : item.scheduleDetail,
      subtitleMaxLines: item.hasDependencyAttention ? 2 : 1,
      onTap: onTaskSelected,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (item.hasDependencyAttention) ...[
            _GanttStatusPill(
              label: item.dependencyHealth.label,
              icon: item.dependencyHealth.icon,
              color: dependencyColor,
              maxWidth: 104,
            ),
            const SizedBox(width: 4),
          ],
          _GanttStatusPill(
            label: item.progressLabel,
            icon: Icons.trending_up_rounded,
            color: healthColor,
            maxWidth: 84,
          ),
          if (onTaskSelected != null) ...[
            const SizedBox(width: 4),
            Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: colorScheme.onSurfaceVariant,
            ),
          ],
        ],
      ),
    );

    if (onTaskSelected == null) return row;

    return Tooltip(message: 'Inspect ${item.title}', child: row);
  }
}


class _GanttStatusPill extends StatelessWidget {
  const _GanttStatusPill({required this.label, required this.icon, required this.color, this.maxWidth});
  final String label;
  final IconData icon;
  final Color color;
  final double? maxWidth;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(maxWidth: maxWidth ?? double.infinity),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.24)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 5),
        Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(color: color, fontWeight: FontWeight.w700))),
      ]),
    ),
  );
}

class _GanttActionButton extends StatelessWidget {
  const _GanttActionButton({required this.label, required this.icon, required this.onPressed, this.compact = false, this.height = 36});
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool compact;
  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: TextButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: compact ? 16 : 18),
      label: Text(label),
      style: TextButton.styleFrom(
        visualDensity: compact ? VisualDensity.compact : VisualDensity.standard,
        padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 12),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    ),
  );
}

class _GanttInfoRow extends StatelessWidget {
  const _GanttInfoRow({
    super.key, required this.title, required this.icon, required this.padding,
    required this.iconBoxSize, required this.iconSize, required this.iconGap,
    required this.iconBackgroundColor, required this.iconForegroundColor,
    required this.backgroundColor, required this.borderColor, required this.titleStyle,
    required this.subtitle, required this.subtitleMaxLines, required this.trailing,
    this.contained = true, this.onTap,
  });
  final String title;
  final IconData icon;
  final EdgeInsetsGeometry padding;
  final double iconBoxSize, iconSize, iconGap;
  final Color iconBackgroundColor, iconForegroundColor, backgroundColor, borderColor;
  final TextStyle? titleStyle;
  final String? subtitle;
  final int subtitleMaxLines;
  final Widget trailing;
  final bool contained;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Material(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: contained ? Border.all(color: borderColor) : null,
          ),
          child: Row(children: [
            Container(
              width: iconBoxSize, height: iconBoxSize, alignment: Alignment.center,
              decoration: BoxDecoration(color: iconBackgroundColor, borderRadius: BorderRadius.circular(9)),
              child: Icon(icon, size: iconSize, color: iconForegroundColor),
            ),
            SizedBox(width: iconGap),
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: titleStyle),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(subtitle!, maxLines: subtitleMaxLines, overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant)),
                ],
              ],
            )),
            const SizedBox(width: 8),
            trailing,
          ]),
        ),
      ),
    );
  }
}
