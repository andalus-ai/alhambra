import 'package:alhambra_plugin_host/alhambra_plugin_host.dart';
import 'package:alhambra_services/alhambra_services.dart';

/// Publishes a point-in-time plugin-host snapshot through the generic Metrics
/// sink. Metric names and label values are deliberately bounded; plugin IDs,
/// contributor IDs, exception text, and other unbounded values are not labels.
final class PluginHostHealthMetricsReporter {
  static const String liveMetric = 'alhambra.plugin_host.live';
  static const String readyMetric = 'alhambra.plugin_host.ready';
  static const String statusMetric = 'alhambra.plugin_host.status';
  static const String pluginCountMetric = 'alhambra.plugin_host.plugins';
  static const String contributorCountMetric =
      'alhambra.plugin_host.contributors';

  final Metrics metrics;

  const PluginHostHealthMetricsReporter({required this.metrics});

  /// Emits gauges for the supplied snapshot. This method does not schedule
  /// polling, retain state, or infer changes between snapshots.
  void report(PluginHostHealthSnapshot snapshot) {
    metrics.gauge(liveMetric, snapshot.live ? 1 : 0);
    metrics.gauge(readyMetric, snapshot.ready ? 1 : 0);
    metrics.gauge(statusMetric, _statusValue(snapshot.status),
        labels: <String, String>{'status': snapshot.status.name});

    for (final requirement in PluginHostPluginRequirement.values) {
      for (final status in PluginHostCheckStatus.values) {
        final count = snapshot.plugins
            .where((plugin) =>
                plugin.requirement == requirement && plugin.status == status)
            .length;
        metrics.gauge(
          pluginCountMetric,
          count.toDouble(),
          labels: <String, String>{
            'requirement': requirement.name,
            'status': status.name,
          },
        );
      }
    }

    for (final status in PluginHostCheckStatus.values) {
      final count = snapshot.contributors
          .where((contributor) => contributor.status == status)
          .length;
      metrics.gauge(
        contributorCountMetric,
        count.toDouble(),
        labels: <String, String>{'status': status.name},
      );
    }
  }

  double _statusValue(PluginHostCheckStatus status) => switch (status) {
        PluginHostCheckStatus.healthy => 0,
        PluginHostCheckStatus.degraded => 1,
        PluginHostCheckStatus.unhealthy => 2,
      };
}
