import 'package:alhambra_plugin_host/alhambra_plugin_host.dart';
import 'package:alhambra_plugin_runtime/alhambra_plugin_runtime.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PluginHostHealthSnapshotCodec', () {
    const codec = PluginHostHealthSnapshotCodec();

    final snapshot = PluginHostHealthSnapshot(
      capturedAt: DateTime.utc(2026, 12, 7, 12, 30),
      lifecycleState: PluginHostState.running,
      live: true,
      ready: true,
      status: PluginHostCheckStatus.degraded,
      plugins: [
        const PluginHostPluginHealth(
          pluginId: 'optional.search',
          requirement: PluginHostPluginRequirement.optional,
          state: PluginRuntimeState.degraded,
          status: PluginHostCheckStatus.degraded,
          summary: 'Plugin state is degraded',
        ),
        const PluginHostPluginHealth(
          pluginId: 'core.persistence',
          requirement: PluginHostPluginRequirement.required,
          state: null,
          status: PluginHostCheckStatus.unhealthy,
          summary: 'No runtime health observation',
        ),
      ],
      contributors: [
        PluginHostHealthCheck(
          id: 'provenance',
          status: PluginHostCheckStatus.healthy,
          summary: 'Integrity verified',
        ),
      ],
    );

    test('round trips every readiness field and preserves ordering', () {
      final encoded = codec.encode(snapshot);
      final decoded = codec.decode(encoded);

      expect(decoded.capturedAt, snapshot.capturedAt);
      expect(decoded.lifecycleState, snapshot.lifecycleState);
      expect(decoded.live, snapshot.live);
      expect(decoded.ready, snapshot.ready);
      expect(decoded.status, snapshot.status);
      expect(decoded.plugins.length, 2);
      expect(decoded.plugins.first.pluginId, 'optional.search');
      expect(decoded.plugins.first.state, PluginRuntimeState.degraded);
      expect(decoded.plugins.last.state, isNull);
      expect(decoded.contributors.single.id, 'provenance');
    });

    test('uses explicit schema version and UTC timestamp', () {
      final json = codec.toJson(snapshot);
      expect(json['schemaVersion'], 1);
      expect(json['capturedAt'], '2026-12-07T12:30:00.000Z');
    });

    test('rejects unknown schema versions', () {
      final json = codec.toJson(snapshot)..['schemaVersion'] = 2;
      expect(() => codec.fromJson(json), throwsFormatException);
    });

    test('rejects unknown enum values instead of silently defaulting', () {
      final json = codec.toJson(snapshot)..['status'] = 'future-status';
      expect(() => codec.fromJson(json), throwsFormatException);
    });

    test('rejects malformed timestamps and missing fields', () {
      final invalidTimestamp = codec.toJson(snapshot)
        ..['capturedAt'] = 'not-a-date';
      expect(
        () => codec.fromJson(invalidTimestamp),
        throwsFormatException,
      );

      final missingReady = codec.toJson(snapshot)..remove('ready');
      expect(() => codec.fromJson(missingReady), throwsFormatException);
    });

    test('rejects a non-object JSON document', () {
      expect(() => codec.decode('[]'), throwsFormatException);
    });
  });
}
