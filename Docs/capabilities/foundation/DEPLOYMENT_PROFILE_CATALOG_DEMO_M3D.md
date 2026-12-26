# Deployment profile Catalog demo composition M3d

**Status:** Implemented; CI evidence pending.  
**Ownership:** The Catalog plugin owns its synthetic fixture schema and read-only UI contract. The Alhambra host owns demo storage, profile-specific plugin selection and a generic namespace-scoped fixture reader. The Catalog plugin maps its own serialized fixture schema into its normal read model.

## Composition

An embedding host may provide a `DemoDomainPluginFactory` to
`runAlhambraApp`. The callback receives the already-isolated demo store and
is evaluated only after the deployment profile resolves to `demo`. It may
return compiled plugins whose fixture contributions are seeded by the host
before plugin startup.

The Catalog composition is:

```dart
runAlhambraApp(
  profileId: 'demo',
  demoDomainPluginFactory: (store) {
    final fixtures = DemoDataNamespaceReader(store);
    return [
      createDemoCommerceCatalogPlugin(
        query: ({required limit}) => fixtures.readFixtures(
          contributorId: CommerceCatalogPlugin.pluginId,
          limit: limit,
        ),
      ),
    ];
  },
);
```

The host's `DemoDataNamespaceReader` reads only the selected contributor's
`plugin/<plugin-id>/` namespace, validates the stable namespace identity and
`synthetic: true` marker, and returns immutable generic records. It never
exposes the backing Hive box or reads another plugin's namespace.

The Catalog plugin owns the mapping from its serialized fixture schema to
`CommerceCatalogProduct`. This keeps Alhambra's host independent of the
Commerce example package and avoids introducing a second Catalog domain model.

## Production boundary

Non-demo profiles never invoke `demoDomainPluginFactory`. A production
Catalog plugin remains an explicitly injected plugin:

```dart
additionalDomainPlugins: [
  CommerceCatalogPlugin(reader: authorizedProductionCatalogReader),
],
```

The production reader remains responsible for tenant/workspace visibility and
authorization. Demo records cannot silently become production fallback data.

## Verification

The host integration tests cover:
- demo profile selection, fixture seeding and rendering all three synthetic
  catalog products through the actual plugin view;
- production composition retaining its injected reader and never invoking the
  demo factory or reading demo storage;
- fail-closed demo composition when the demo store is absent;
- namespace isolation, stable ordering, immutable records and rejection of
  non-synthetic fixtures.

The generic host reader is read-only and does not own Product, Pricing,
Inventory, customer identity, authorization or catalog writes.
