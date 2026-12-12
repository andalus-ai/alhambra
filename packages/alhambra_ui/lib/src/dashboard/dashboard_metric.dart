import 'package:flutter/material.dart';

/// Neutral metric data for dashboards, overview pages and summary surfaces.
@immutable
class DashboardMetric {
  const DashboardMetric({
    required this.label,
    required this.value,
    this.icon,
    this.description,
    this.comparisonLabel,
    this.changeIsPositive,
  });

  final String label;
  final String value;
  final IconData? icon;
  final String? description;
  final String? comparisonLabel;

  /// Host-defined meaning of the comparison. Null means direction is unknown
  /// or should not be represented as positive/negative.
  final bool? changeIsPositive;
}

/// A theme-aware metric card with optional host-provided comparison context.
class DashboardMetricCard extends StatelessWidget {
  const DashboardMetricCard({required this.metric, super.key});

  final DashboardMetric metric;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final directionColor = switch (metric.changeIsPositive) {
      true => theme.colorScheme.primary,
      false => theme.colorScheme.error,
      null => theme.colorScheme.onSurfaceVariant,
    };

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(metric.label, style: theme.textTheme.titleSmall),
                ),
                if (metric.icon != null)
                  Icon(metric.icon, color: theme.colorScheme.onSurfaceVariant),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              metric.value,
              style: theme.textTheme.headlineMedium,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            if (metric.description != null) ...[
              const SizedBox(height: 4),
              Text(
                metric.description!,
                style: theme.textTheme.bodySmall,
              ),
            ],
            if (metric.comparisonLabel != null) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  if (metric.changeIsPositive != null) ...[
                    Icon(
                      metric.changeIsPositive!
                          ? Icons.trending_up
                          : Icons.trending_down,
                      size: 16,
                      color: directionColor,
                    ),
                    const SizedBox(width: 4),
                  ],
                  Expanded(
                    child: Text(
                      metric.comparisonLabel!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: directionColor,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Responsive grid for metric cards, based on available width, not screen size.
class DashboardMetricGrid extends StatelessWidget {
  const DashboardMetricGrid({
    required this.metrics,
    this.minCardWidth = 220,
    this.maxColumns = 4,
    this.spacing = 16,
    super.key,
  }) : assert(minCardWidth > 0),
       assert(maxColumns > 0),
       assert(spacing >= 0);

  final List<DashboardMetric> metrics;
  final double minCardWidth;
  final int maxColumns;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (metrics.isEmpty) return const SizedBox.shrink();
        final availableWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        final columns = ((availableWidth + spacing) /
                (minCardWidth + spacing))
            .floor()
            .clamp(1, maxColumns);
        final cardWidth =
            (availableWidth - (columns - 1) * spacing) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final metric in metrics)
              SizedBox(
                width: cardWidth,
                child: DashboardMetricCard(metric: metric),
              ),
          ],
        );
      },
    );
  }
}
