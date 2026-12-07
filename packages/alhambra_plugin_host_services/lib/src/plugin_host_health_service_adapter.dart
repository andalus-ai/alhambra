import 'package:alhambra_plugin_host/alhambra_plugin_host.dart';
import 'package:alhambra_services/alhambra_services.dart';

/// A health snapshot paired with the generic services projection.
///
/// [snapshot] is authoritative for host-specific liveness and readiness.
/// [healthReport] is the portable [HealthReport] projection for consumers that
/// only understand the generic health contract.
final class PluginHostHealthReport {
  final PluginHostHealthSnapshot snapshot;
  final HealthReport healthReport;

  const PluginHostHealthReport({
    required this.snapshot,
    required this.healthReport,
  });

  bool get live => snapshot.live;

  bool get ready => snapshot.ready;
}

/// Adapts a plugin host's point-in-time health monitor to [HealthService].
///
/// The generic [HealthReport] has one aggregate status and cannot represent
/// liveness and readiness independently. Use [checkHost] when a caller needs
/// both host signals; [check] is the intentionally lossy generic projection.
final class PluginHostHealthServiceAdapter implements HealthService {
  final PluginHostHealthMonitor monitor;
  final DateTime Function() clock;

  PluginHostHealthServiceAdapter({
    required this.monitor,
    DateTime Function()? clock,
  }) : clock = clock ?? DateTime.now;

  /// Returns the rich host report, retaining independent live and ready flags.
  Future<PluginHostHealthReport> checkHost() async {
    final snapshot = await monitor.snapshot(at: clock().toUtc());
    final checks = <HealthCheck>[
      HealthCheck(
        name: 'plugin-host.live',
        status: snapshot.live ? HealthStatus.healthy : HealthStatus.unhealthy,
        message: snapshot.live ? 'Host process is live' : 'Host is not live',
        metadata: <String, Object?>{
          'lifecycleState': snapshot.lifecycleState.name,
        },
      ),
      HealthCheck(
        name: 'plugin-host.ready',
        status: snapshot.ready ? HealthStatus.healthy : HealthStatus.unhealthy,
        message: snapshot.ready ? 'Host is ready' : 'Host is not ready',
      ),
      HealthCheck(
        name: 'plugin-host.aggregate',
        status: _mapStatus(snapshot.status),
        message: 'Aggregate plugin-host health',
      ),
      ...snapshot.plugins.map(
        (plugin) => HealthCheck(
          name: 'plugin.${plugin.pluginId}',
          status: _mapStatus(plugin.status),
          message: plugin.summary,
          metadata: <String, Object?>{
            'requirement': plugin.requirement.name,
            'state': plugin.state?.name ?? 'unknown',
          },
        ),
      ),
      ...snapshot.contributors.map(
        (contributor) => HealthCheck(
          name: 'contributor.${contributor.id}',
          status: _mapStatus(contributor.status),
          message: contributor.summary,
        ),
      ),
    ];

    return PluginHostHealthReport(
      snapshot: snapshot,
      healthReport: HealthReport(
        checks: List<HealthCheck>.unmodifiable(checks),
        checkedAt: snapshot.capturedAt,
      ),
    );
  }

  @override
  Future<HealthReport> check() async => (await checkHost()).healthReport;

  HealthStatus _mapStatus(PluginHostCheckStatus status) => switch (status) {
        PluginHostCheckStatus.healthy => HealthStatus.healthy,
        PluginHostCheckStatus.degraded => HealthStatus.degraded,
        PluginHostCheckStatus.unhealthy => HealthStatus.unhealthy,
      };
}
