import 'package:alhambra_plugin_host/alhambra_plugin_host.dart';
import 'package:alhambra_plugin_host_services/alhambra_plugin_host_services.dart';
import 'package:alhambra_plugin_runtime/alhambra_plugin_runtime.dart';
import 'package:alhambra_services/alhambra_services.dart';
import 'package:test/test.dart';

void main() {
  late PluginHostLifecycle lifecycle;
  late PluginRuntimeHealthRegistry registry;
  late PluginHostHealthMonitor monitor;

  setUp(() {
    final manager = PluginManager();
    lifecycle = PluginHostLifecycle(
      startupCoordinator: PluginStartupCoordinator(manager: manager),
      shutdownCoordinator: PluginShutdownCoordinator(manager: manager),
      discoveredPlugins: const [],
      compiledPlugins: const {},
    );
    registry = PluginRuntimeHealthRegistry();
    monitor = PluginHostHealthMonitor(
      lifecycle: lifecycle,
      pluginHealth: registry,
    );
  });

  test('generic report retains liveness and readiness checks', () async {
    final adapter = PluginHostHealthServiceAdapter(
      monitor: monitor,
      clock: () => DateTime.utc(2026, 1, 2),
    );

    final hostReport = await adapter.checkHost();
    final genericReport = await adapter.check();

    expect(hostReport.live, isTrue);
    expect(hostReport.ready, isFalse);
    expect(hostReport.healthReport.checks.map((c) => c.name),
        containsAll(['plugin-host.live', 'plugin-host.ready']));
    expect(genericReport.checkedAt, DateTime.utc(2026, 1, 2));
    expect(genericReport.overall, HealthStatus.unhealthy);
  });

  test('running host is reported ready', () async {
    final startup = await lifecycle.start();
    expect(startup.succeeded, isTrue);

    final result =
        await PluginHostHealthServiceAdapter(monitor: monitor).checkHost();

    expect(result.live, isTrue);
    expect(result.ready, isTrue);
    expect(result.healthReport.overall, HealthStatus.healthy);
  });

  test('maps plugin observations and contributors to generic checks', () async {
    registry.observe(
      pluginId: 'search',
      state: PluginRuntimeState.degraded,
    );
    final contributor = _FixedContributor(
      PluginHostHealthCheck(
        id: 'database',
        status: PluginHostCheckStatus.healthy,
        summary: 'Database reachable',
      ),
    );
    final localMonitor = PluginHostHealthMonitor(
      lifecycle: lifecycle,
      pluginHealth: registry,
      pluginPolicies: [
        PluginHostPluginPolicy(
          pluginId: 'search',
          requirement: PluginHostPluginRequirement.optional,
        ),
      ],
      contributors: [contributor],
    );

    final report = await PluginHostHealthServiceAdapter(
      monitor: localMonitor,
    ).check();

    expect(report.checks.map((c) => c.name),
        containsAll(['plugin.search', 'contributor.database']));
    expect(
      report.checks.firstWhere((c) => c.name == 'plugin.search').status,
      HealthStatus.degraded,
    );
  });
}

final class _FixedContributor implements PluginHostHealthContributor {
  final PluginHostHealthCheck result;

  _FixedContributor(this.result);

  @override
  String get id => result.id;

  @override
  Future<PluginHostHealthCheck> check() async => result;
}
