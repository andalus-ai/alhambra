import 'package:alhambra_plugin_host/alhambra_plugin_host.dart';
import 'package:alhambra_plugin_host_services/alhambra_plugin_host_services.dart';
import 'package:alhambra_plugin_runtime/alhambra_plugin_runtime.dart';
import 'package:alhambra_services/alhambra_services.dart';
import 'package:test/test.dart';

void main() {
  test('reports bounded aggregate and category gauges', () {
    final metrics = InMemoryMetrics();
    final snapshot = PluginHostHealthSnapshot(
      capturedAt: DateTime.utc(2026),
      lifecycleState: PluginHostState.running,
      live: true,
      ready: false,
      status: PluginHostCheckStatus.degraded,
      plugins: const [
        PluginHostPluginHealth(
          pluginId: 'tenant-specific-plugin-id',
          requirement: PluginHostPluginRequirement.optional,
          state: PluginRuntimeState.degraded,
          status: PluginHostCheckStatus.degraded,
          summary: 'Reduced capacity',
        ),
      ],
      contributors: const [
        PluginHostHealthCheck(
          id: 'database-instance-42',
          status: PluginHostCheckStatus.unhealthy,
          summary: 'Unavailable',
        ),
      ],
    );

    const PluginHostHealthMetricsReporter(metrics: metrics).report(snapshot);

    expect(metrics.records.any((r) =>
        r.name == PluginHostHealthMetricsReporter.liveMetric && r.value == 1),
        isTrue);
    expect(metrics.records.any((r) =>
        r.name == PluginHostHealthMetricsReporter.readyMetric && r.value == 0),
        isTrue);
    expect(metrics.records.any((r) =>
        r.name == PluginHostHealthMetricsReporter.pluginCountMetric &&
        r.labels['requirement'] == 'optional' &&
        r.labels['status'] == 'degraded' &&
        r.value == 1),
        isTrue);
    expect(metrics.records.any((r) =>
        r.labels.values.contains('tenant-specific-plugin-id') ||
        r.labels.values.contains('database-instance-42')),
        isFalse);
  });
}
