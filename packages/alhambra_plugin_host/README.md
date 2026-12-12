# alhambra_plugin_host

A host composition package for coordinating Alhambra plugin startup/shutdown
and adapting resolved plugin UI contributions into product presentation
surfaces.

## Responsibilities

- Delegates dependency ordering, plugin activation, and startup rollback to
  PluginStartupCoordinator.
- Delegates reverse dependency-order deactivation and per-plugin failure
  aggregation to PluginShutdownCoordinator.
- Disposes host resources in reverse registration order, after plugin shutdown.
- Continues disposing independent resources after a disposal failure.
- Preserves resources when shutdown preflight fails, because active plugins may
  still depend on them.
- Projects already-resolved custom-widget contributions into dashboard section
  descriptors without introducing a second contribution registry or lifecycle.

## Dashboard contribution adapter

The host resolves the existing UI contribution surface first, then adapts the
result using explicit host-owned labels:

    final resolved = surfaceResolver.resolve(
      surfaceId: 'alhambra.dashboard.home',
      context: contributionContext,
    );

    final sections = dashboardSectionsFromResolvedUiContributions(
      contributions: resolved,
      surfaceId: 'alhambra.dashboard.home',
      context: contributionContext,
      metadataByContributionId: const {
        'commerce.orders': DashboardSectionMetadata(
          title: 'Recent orders',
          description: 'Orders awaiting attention',
        ),
      },
    );

The adapter accepts only UiCustomWidgetContribution values on the requested
surface that have explicit metadata. It preserves resolver order and delegates
widget building to the original contribution with the same contribution
context. Non-widget contributions, unrelated surfaces and unlabeled widgets
are omitted.

Registration and cleanup remain owned by UiContributionRegistry and plugin
lifecycle. After a registration lease is disposed or an owner is unregistered,
the next resolver snapshot no longer contains that contribution. Hosts should
rebuild the projection when the runtime's surface-change stream emits.

Dashboard visibility is not authorization. Widget data providers and service
boundaries must independently enforce tenant and principal scope.

## Bootstrap

The application constructs infrastructure first, then passes its compiled
plugins, discovered manifests, coordinators, and resource disposers to the
host lifecycle object.

    final manager = PluginManager();
    final persistence = openApplicationPersistence();
    final httpClient = createHttpClient();

    final lifecycle = PluginHostLifecycle(
      startupCoordinator: PluginStartupCoordinator(manager: manager),
      shutdownCoordinator: PluginShutdownCoordinator(manager: manager),
      discoveredPlugins: discoveredPlugins,
      compiledPlugins: compiledPlugins,
      resources: [
        PluginHostResource(id: 'persistence', dispose: persistence.close),
        PluginHostResource(id: 'http-client', dispose: httpClient.close),
      ],
    );

    final startup = await lifecycle.start();
    if (!startup.succeeded) return;

    final shutdown = await lifecycle.shutdown();
    if (!shutdown.succeeded) {
      // Log plugin and resource failures; do not hide partial shutdown.
    }

Resources are closed in reverse registration order. The host must stop
accepting work and drain in-flight requests before calling shutdown.

## Important behavior

- Startup is one-shot. A failed startup closes registered resources; create a
  new host lifecycle instance for a fresh startup attempt.
- Shutdown is idempotent after successful resource disposal.
- If plugin shutdown preflight fails, no plugin callback is attempted and
  resources remain open. Supply corrected discovery input to a later shutdown
  call.
- If a plugin shutdown hook fails after deactivation is attempted, the runtime
  still performs its documented manager cleanup; remaining plugins are
  attempted and host resources are then disposed. The report remains failed.
- A resource disposer that throws is reported; disposal continues. Successfully
  disposed resources are not disposed a second time. A later shutdown retries
  only failed disposers; callbacks should be idempotent.

## Readiness and health

Use PluginHostHealthMonitor to produce a read-only snapshot combining host
lifecycle, required/optional plugin observations, and optional infrastructure
health contributors. It does not create endpoints, schedule probes, restart
plugins, or perform recovery.

See Docs/PLUGIN_HOST_READINESS_AND_HEALTH.md and
Docs/PLUGIN_HOST_HEALTH_TRANSPORT_CONTRACT.md for details.
