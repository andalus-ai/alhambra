# Dashboard Plugin Host Adapter — M11

## Scope

M11 connects the M10 dashboard composition API to Alhambra's existing UI contribution runtime. It does so in alhambra_plugin_host, not in alhambra_ui, so the UI package remains presentation-only.

## Resolution flow

1. A compiled plugin registers its existing UiCustomWidgetContribution with the established UiContributionRegistry.
2. The host calls UiSurfaceResolver.resolve(surfaceId, context). Scope matching, when predicates, contribution policy and runtime ordering remain owned by alhambra_plugin_runtime.
3. The host supplies the resolved contributions, same UiContributionContext, dashboard surface ID and explicit metadata map to dashboardSectionsFromResolvedUiContributions.
4. The adapter selects only custom-widget contributions on that surface with explicit host metadata, preserving the resolved order and stable contribution IDs.
5. The host passes the resulting descriptors and a product-owned DashboardProfile to DashboardComposition.

The adapter does not read the raw registry or bypass the resolver. Non-widget contributions, other surfaces and contributions without host metadata are omitted.

## Lifecycle behavior

The adapter is a pure projection over a resolved snapshot. It owns no registration lease. When the existing contribution registration is disposed or its owner is unregistered, a subsequent resolver call no longer includes it, and a subsequent adapter projection no longer renders it. Hosts should rebuild the projection in response to the runtime's existing surface-change stream.

## Ownership

- Plugin API: contribution contracts and stable IDs.
- Plugin runtime: registration, lifecycle leases, scope/predicate/policy filtering and ordering.
- Plugin host: dashboard surface selection, explicit display metadata, projection and composition.
- Product host: dashboard profile selection and user layout preferences.
- Service boundary: tenant filtering, authorization and data access.
- alhambra_ui: profile-driven rendering only.

A dashboard section being present or visible is not an authorization grant. The widget's data provider must independently enforce tenant and principal scope.

## Example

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

    final dashboard = DashboardComposition(
      profile: commerceDashboardProfile,
      contributions: sections,
    );

## Validation

The focused plugin-host workflow covers package integration. It must pass before this milestone is considered validated.
