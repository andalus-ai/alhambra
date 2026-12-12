/// Formatting contract for a host-supplied analytics metric.
enum ProjectAnalyticsMetricFormat { count, decimal, percentage, duration }

/// A metric's comparison is supplied by the host; the UI does not infer
/// whether an increase is good or bad (for example, bounce rate).
final class ProjectAnalyticsMetric {
  ProjectAnalyticsMetric({
    required this.id,
    required this.label,
    required this.value,
    required this.format,
    this.comparisonValue,
    this.comparisonLabel,
    this.changeIsPositive,
  }) {
    if (id.trim().isEmpty || label.trim().isEmpty) {
      throw ArgumentError('Metric id and label must not be empty.');
    }
    if (!value.isFinite ||
        (comparisonValue != null && !comparisonValue!.isFinite)) {
      throw ArgumentError('Metric values must be finite.');
    }
    switch (format) {
      case ProjectAnalyticsMetricFormat.count:
        if (value < 0 ||
            value != value.roundToDouble() ||
            (comparisonValue != null &&
                (comparisonValue! < 0 ||
                    comparisonValue != comparisonValue!.roundToDouble()))) {
          throw ArgumentError('Count metrics must be non-negative integers.');
        }
      case ProjectAnalyticsMetricFormat.percentage:
        if (value < 0 ||
            value > 1 ||
            (comparisonValue != null &&
                (comparisonValue! < 0 || comparisonValue! > 1))) {
          throw ArgumentError('Percentage metrics must be ratios from 0 to 1.');
        }
      case ProjectAnalyticsMetricFormat.duration:
        if (value < 0 || (comparisonValue != null && comparisonValue! < 0)) {
          throw ArgumentError('Duration metrics must be non-negative.');
        }
      case ProjectAnalyticsMetricFormat.decimal:
        break;
    }
    if ((comparisonValue == null) != (comparisonLabel == null)) {
      throw ArgumentError(
        'Comparison value and label must be provided together.',
      );
    }
    if (changeIsPositive != null && comparisonValue == null) {
      throw ArgumentError('A positive/negative change needs a comparison.');
    }
  }

  final String id;
  final String label;
  final double value;
  final ProjectAnalyticsMetricFormat format;
  final double? comparisonValue;
  final String? comparisonLabel;
  final bool? changeIsPositive;
}

final class ProjectAnalyticsPageRow {
  ProjectAnalyticsPageRow({
    required this.path,
    required this.views,
    required this.uniqueVisitors,
    this.bounceRate,
    this.averageDuration,
  }) {
    if (path.trim().isEmpty || views < 0 || uniqueVisitors < 0) {
      throw ArgumentError('Page path and counts must be valid.');
    }
    if (bounceRate != null &&
        (!bounceRate!.isFinite || bounceRate! < 0 || bounceRate! > 1)) {
      throw ArgumentError.value(bounceRate, 'bounceRate', 'Must be 0..1.');
    }
    if (averageDuration != null && averageDuration!.isNegative) {
      throw ArgumentError.value(averageDuration, 'averageDuration');
    }
  }

  final String path;
  final int views;
  final int uniqueVisitors;

  /// Ratio from 0 to 1, not a percentage number from 0 to 100.
  final double? bounceRate;
  final Duration? averageDuration;
}

final class ProjectAnalyticsDeviceShare {
  ProjectAnalyticsDeviceShare({required this.device, required this.share}) {
    if (device.trim().isEmpty || !share.isFinite || share < 0 || share > 1) {
      throw ArgumentError('Device share must be between 0 and 1.');
    }
  }

  final String device;

  /// Ratio from 0 to 1. The host is responsible for normalization.
  final double share;
}

/// Immutable presentation snapshot. Authorization and tenant/workspace
/// filtering must already have been applied by the host provider.
final class ProjectAnalyticsOverview {
  ProjectAnalyticsOverview({
    required this.generatedAtUtc,
    required List<ProjectAnalyticsMetric> metrics,
    required List<ProjectAnalyticsPageRow> topPages,
    required List<ProjectAnalyticsDeviceShare> deviceBreakdown,
  }) : metrics = List.unmodifiable(metrics),
       topPages = List.unmodifiable(topPages),
       deviceBreakdown = List.unmodifiable(deviceBreakdown) {
    if (!generatedAtUtc.isUtc) {
      throw ArgumentError('generatedAtUtc must be UTC.');
    }
    final metricIds = this.metrics.map((metric) => metric.id).toSet();
    if (metricIds.length != this.metrics.length) {
      throw ArgumentError('Metric IDs must be unique.');
    }
    if (this.topPages.length > 100) {
      throw ArgumentError('Top pages must not exceed 100 rows.');
    }
    if (this.deviceBreakdown.fold<double>(0, (sum, item) => sum + item.share) >
        1.000001) {
      throw ArgumentError('Device shares must not sum to more than 1.');
    }
  }

  final DateTime generatedAtUtc;
  final List<ProjectAnalyticsMetric> metrics;
  final List<ProjectAnalyticsPageRow> topPages;
  final List<ProjectAnalyticsDeviceShare> deviceBreakdown;
}
