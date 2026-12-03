import 'dart:io';

import 'package:alhambra_plugin_api/alhambra_plugin_api.dart';
import 'package:alhambra_plugin_host/alhambra_plugin_host.dart';
import 'package:alhambra_plugin_runtime/alhambra_plugin_runtime.dart';
import 'package:flutter_test/flutter_test.dart';

final class _HealthContributor implements PluginHostHealthContributor {
  @override
  final String id;
  final PluginHostHealthCheck Function() result;

  _HealthContributor(this.id, this.result);

  @override
  Future<PluginHostHealthCheck> check() async => result();
}

DiscoveredPlugin _discovered(String id) => DiscoveredPlugin(
      manifest: ExtensionManifest(id: id, name: id, version: '1.0.0'),
      directory: Directory('/plugins/$id'),
    );

PluginHostLifecycle _host() {
  final manager = PluginManager();
  return PluginHostLifecycle(
    startupCoordinator: PluginStartupCoordinator(manager: manager),
    shutdownCoordinator: PluginShutdownCoordinator(manager: manager),
    discoveredPlugins: [],
    compiledPlugins: {},
  );
}

void main() {
  group('PluginHostHealthMonitor', () {
    test('is not ready before lifecycle startup and ready after startup', () async {
      final health = PluginRuntimeHealthRegistry();
      final host = _host();
      final monitor = PluginHostHealthMonitor(
        lifecycle: host,
        pluginHealth: health,
      );

      final before = await monitor.snapshot();
      expect(before.live, isTrue);
      expect(before.ready, isFalse);
      expect(before.status, PluginHostCheckStatus.unhealthy);

      expect((await host.start()).succeeded, isTrue);
      final after = await monitor.snapshot();
      expect(after.live, isTrue);
      expect(after.ready, isTrue);
      expect(after.status, PluginHostCheckStatus.healthy);
    });

    test('required plugin failure blocks readiness', () async {
      final health = PluginRuntimeHealthRegistry()
        ..observe(
          pluginId: 'required.plugin',
          state: PluginRuntimeState.failed,
        );
      final host = _host();
      await host.start();

      final monitor = PluginHostHealthMonitor(
        lifecycle: host,
        pluginHealth: health,
        pluginPolicies: [
          PluginHostPluginPolicy(pluginId: 'required.plugin'),
        ],
      );

      final result = await monitor.snapshot();
      expect(result.ready, isFalse);
      expect(result.status, PluginHostCheckStatus.unhealthy);
      expect(result.plugins.single.status, PluginHostCheckStatus.unhealthy);
    });

    test('optional plugin failure degrades but does not block readiness', () async {
      final health = PluginRuntimeHealthRegistry()
        ..observe(
          pluginId: 'optional.plugin',
          state: PluginRuntimeState.failed,
        );
      final host = _host();
      await host.start();

      final monitor = PluginHostHealthMonitor(
        lifecycle: host,
        pluginHealth: health,
        pluginPolicies: [
          PluginHostPluginPolicy(
            pluginId: 'optional.plugin',
            requirement: PluginHostPluginRequirement.optional,
          ),
        ],
      );

      final result = await monitor.snapshot();
      expect(result.ready, isTrue);
      expect(result.status, PluginHostCheckStatus.degraded);
      expect(result.plugins.single.requirement,
          PluginHostPluginRequirement.optional);
    });

    test('degraded plugin and contributor remain visible', () async {
      final health = PluginRuntimeHealthRegistry()
        ..observe(
          pluginId: 'optional.plugin',
          state: PluginRuntimeState.degraded,
        );
      final host = _host();
      await host.start();

      final monitor = PluginHostHealthMonitor(
        lifecycle: host,
        pluginHealth: health,
        pluginPolicies: [
          PluginHostPluginPolicy(
            pluginId: 'optional.plugin',
            requirement: PluginHostPluginRequirement.optional,
          ),
        ],
        contributors: [
          _HealthContributor(
            'provenance-store',
            () => PluginHostHealthCheck(
              id: 'provenance-store',
              status: PluginHostCheckStatus.degraded,
              summary: 'WAL checkpoint is pending',
            ),
          ),
        ],
      );

      final result = await monitor.snapshot();
      expect(result.ready, isTrue);
      expect(result.status, PluginHostCheckStatus.degraded);
      expect(result.contributors.single.id, 'provenance-store');
    });

    test('unhealthy infrastructure contributor blocks readiness', () async {
      final host = _host();
      await host.start();
      final monitor = PluginHostHealthMonitor(
        lifecycle: host,
        pluginHealth: PluginRuntimeHealthRegistry(),
        contributors: [
          _HealthContributor(
            'database',
            () => PluginHostHealthCheck(
              id: 'database',
              status: PluginHostCheckStatus.unhealthy,
              summary: 'Database unavailable',
            ),
          ),
        ],
      );

      final result = await monitor.snapshot();
      expect(result.ready, isFalse);
      expect(result.status, PluginHostCheckStatus.unhealthy);
    });

    test('contributor exception is converted to a sanitized failed check',
        () async {
      final host = _host();
      await host.start();
      final monitor = PluginHostHealthMonitor(
        lifecycle: host,
        pluginHealth: PluginRuntimeHealthRegistry(),
        contributors: [
          _HealthContributor(
            'database',
            () => throw StateError('postgres://user:secret@host/db'),
          ),
        ],
      );

      final result = await monitor.snapshot();
      expect(result.ready, isFalse);
      expect(result.contributors.single.summary, contains('StateError'));
      expect(result.contributors.single.summary, isNot(contains('secret')));
    });

    test('stopped and failed lifecycle states are not live', () async {
      final health = PluginRuntimeHealthRegistry();
      final stoppedHost = _host();
      await stoppedHost.shutdown();
      final stopped = await PluginHostHealthMonitor(
        lifecycle: stoppedHost,
        pluginHealth: health,
      ).snapshot();
      expect(stopped.live, isFalse);
      expect(stopped.ready, isFalse);

      final failedHost = PluginHostLifecycle(
        startupCoordinator: PluginStartupCoordinator(manager: PluginManager()),
        shutdownCoordinator:
            PluginShutdownCoordinator(manager: PluginManager()),
        discoveredPlugins: [_discovered('missing')],
        compiledPlugins: {},
      );
      await failedHost.start();
      final failed = await PluginHostHealthMonitor(
        lifecycle: failedHost,
        pluginHealth: health,
      ).snapshot();
      expect(failed.live, isFalse);
      expect(failed.ready, isFalse);
    });

    test('rejects duplicate plugin and contributor IDs', () {
      final host = _host();
      final health = PluginRuntimeHealthRegistry();
      expect(
        () => PluginHostHealthMonitor(
          lifecycle: host,
          pluginHealth: health,
          pluginPolicies: [
            PluginHostPluginPolicy(pluginId: 'same'),
            PluginHostPluginPolicy(pluginId: 'same'),
          ],
        ),
        throwsArgumentError,
      );
      expect(
        () => PluginHostHealthMonitor(
          lifecycle: host,
          pluginHealth: health,
          contributors: [
            _HealthContributor(
              'same',
              () => PluginHostHealthCheck(
                id: 'same',
                status: PluginHostCheckStatus.healthy,
                summary: 'ok',
              ),
            ),
            _HealthContributor(
              'same',
              () => PluginHostHealthCheck(
                id: 'same',
                status: PluginHostCheckStatus.healthy,
                summary: 'ok',
              ),
            ),
          ],
        ),
        throwsArgumentError,
      );
    });
  });
}
