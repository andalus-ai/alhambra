import 'package:alhambra_plugin_runtime/alhambra_plugin_runtime.dart';

import 'plugin_host_lifecycle.dart';

/// Operational result of one host health check.
enum PluginHostCheckStatus {
  healthy,
  degraded,
  unhealthy,
}

/// Whether a plugin is required for this host's readiness contract.
enum PluginHostPluginRequirement {
  required,
  optional,
}

/// A host-level policy for one discovered plugin.
///
/// This policy belongs to the application composition root, not the plugin
/// manifest: the same plugin can be optional in one host and required in another.
final class PluginHostPluginPolicy {
  final String pluginId;
  final PluginHostPluginRequirement requirement;

  PluginHostPluginPolicy({
    required this.pluginId,
    this.requirement = PluginHostPluginRequirement.required,
  }) {
    if (pluginId.trim().isEmpty) {
      throw ArgumentError.value(pluginId, 'pluginId', 'Must not be empty');
    }
  }
}

/// A point-in-time result produced by a host-owned infrastructure adapter.
final class PluginHostHealthCheck {
  final String id;
  final PluginHostCheckStatus status;
  final String summary;

  PluginHostHealthCheck({
    required this.id,
    required this.status,
    required this.summary,
  }) {
    if (id.trim().isEmpty) {
      throw ArgumentError.value(id, 'id', 'Must not be empty');
    }
  }
}

/// Optional adapter contract for storage, provenance, messaging, or other
/// infrastructure health. Implementations should be bounded and read-only.
abstract interface class PluginHostHealthContributor {
  String get id;

  Future<PluginHostHealthCheck> check();
}

/// A normalized plugin readiness observation.
final class PluginHostPluginHealth {
  final String pluginId;
  final PluginHostPluginRequirement requirement;
  final PluginRuntimeState? state;
  final PluginHostCheckStatus status;
  final String summary;

  const PluginHostPluginHealth({
    required this.pluginId,
    required this.requirement,
    required this.state,
    required this.status,
    required this.summary,
  });
}

/// Immutable host health view. It is a point-in-time projection, not a
/// transactionally consistent snapshot across independent contributors.
final class PluginHostHealthSnapshot {
  final DateTime capturedAt;
  final PluginHostState lifecycleState;
  final bool live;
  final bool ready;
  final PluginHostCheckStatus status;
  final List<PluginHostPluginHealth> plugins;
  final List<PluginHostHealthCheck> contributors;

  PluginHostHealthSnapshot({
    required this.capturedAt,
    required this.lifecycleState,
    required this.live,
    required this.ready,
    required this.status,
    Iterable<PluginHostPluginHealth> plugins = const [],
    Iterable<PluginHostHealthCheck> contributors = const [],
  })  : plugins = List.unmodifiable(plugins),
        contributors = List.unmodifiable(contributors);
}

/// Read-only readiness aggregator for an application plugin host.
///
/// The monitor never invokes plugin code, changes lifecycle state, or attempts
/// recovery. The application supplies required/optional policy and any
/// infrastructure contributors it wants included in readiness.
final class PluginHostHealthMonitor {
  final PluginHostLifecycle lifecycle;
  final PluginRuntimeHealthRegistry pluginHealth;
  final List<PluginHostPluginPolicy> pluginPolicies;
  final List<PluginHostHealthContributor> contributors;

  PluginHostHealthMonitor({
    required this.lifecycle,
    required this.pluginHealth,
    Iterable<PluginHostPluginPolicy>? pluginPolicies,
    Iterable<PluginHostHealthContributor> contributors = const [],
  })  : pluginPolicies = List.unmodifiable(
          pluginPolicies ??
              lifecycle.discoveredPlugins.map(
                (plugin) => PluginHostPluginPolicy(
                  pluginId: plugin.manifest.id,
                ),
              ),
        ),
        contributors = List.unmodifiable(contributors) {
    final pluginIds = <String>{};
    for (final policy in this.pluginPolicies) {
      if (!pluginIds.add(policy.pluginId.trim())) {
        throw ArgumentError('Duplicate plugin health policy "${policy.pluginId}".');
      }
    }
    final contributorIds = <String>{};
    for (final contributor in this.contributors) {
      final id = contributor.id.trim();
      if (id.isEmpty || !contributorIds.add(id)) {
        throw ArgumentError('Health contributor IDs must be non-empty and unique.');
      }
    }
  }

  Future<PluginHostHealthSnapshot> snapshot({DateTime? at}) async {
    final lifecycleState = lifecycle.state;
    final pluginResults = <PluginHostPluginHealth>[];
    var hasRequiredPluginFailure = false;
    var hasOptionalPluginFailure = false;

    for (final policy in pluginPolicies) {
      final state = pluginHealth.snapshotOf(policy.pluginId)?.state;
      final isActive = state == PluginRuntimeState.active;
      final isDegraded = state == PluginRuntimeState.degraded;
      final required =
          policy.requirement == PluginHostPluginRequirement.required;
      final checkStatus = isActive
          ? PluginHostCheckStatus.healthy
          : isDegraded
              ? PluginHostCheckStatus.degraded
              : required
                  ? PluginHostCheckStatus.unhealthy
                  : PluginHostCheckStatus.degraded;

      if (required && !isActive) hasRequiredPluginFailure = true;
      if (!required && !isActive) hasOptionalPluginFailure = true;

      pluginResults.add(
        PluginHostPluginHealth(
          pluginId: policy.pluginId,
          requirement: policy.requirement,
          state: state,
          status: checkStatus,
          summary: isActive
              ? 'Active'
              : state == null
                  ? 'No runtime health observation'
                  : 'Plugin state is ${state.name}',
        ),
      );
    }

    final contributorResults = <PluginHostHealthCheck>[];
    var hasContributorDegradation = false;
    var hasContributorFailure = false;
    for (final contributor in contributors) {
      try {
        final result = await contributor.check();
        contributorResults.add(result);
        if (result.status == PluginHostCheckStatus.degraded) {
          hasContributorDegradation = true;
        } else if (result.status == PluginHostCheckStatus.unhealthy) {
          hasContributorFailure = true;
        }
      } catch (error) {
        // Do not expose arbitrary exception messages, which may contain
        // credentials, connection strings, or other sensitive details.
        contributorResults.add(
          PluginHostHealthCheck(
            id: contributor.id,
            status: PluginHostCheckStatus.unhealthy,
            summary: 'Health check failed (${error.runtimeType})',
          ),
        );
        hasContributorFailure = true;
      }
    }

    final live = lifecycleState != PluginHostState.stopped &&
        lifecycleState != PluginHostState.failed;
    final lifecycleReady = lifecycleState == PluginHostState.running;
    final ready = live &&
        lifecycleReady &&
        !hasRequiredPluginFailure &&
        !hasContributorFailure;

    final status = !live || !lifecycleReady || hasRequiredPluginFailure ||
            hasContributorFailure
        ? PluginHostCheckStatus.unhealthy
        : hasOptionalPluginFailure || hasContributorDegradation
            ? PluginHostCheckStatus.degraded
            : PluginHostCheckStatus.healthy;

    return PluginHostHealthSnapshot(
      capturedAt: at ?? DateTime.now().toUtc(),
      lifecycleState: lifecycleState,
      live: live,
      ready: ready,
      status: status,
      plugins: pluginResults,
      contributors: contributorResults,
    );
  }
}
