# Deployment profile Catalog demo composition M3d

**Status:** Implemented; CI evidence pending.  
**Ownership:** The Catalog plugin owns its synthetic fixture schema and read-only UI contract. The Alhambra host owns demo storage, profile-specific composition and the adapter that projects namespaced records into the plugin's read port.

## Composition

An embedding host may provide a `DemoDomainPluginFactory` to
`runAlhambraApp`. The callback receives the already-isolated demo store and
is evaluated only after the deployment profile has resolved to `demo`.
It may return compiled plugins whose fixture contributions are then seeded
by the host before plugin startup.

The Catalog composition is:

```dart
runAlhambraApp(
  profileId: 'demo',
  demoDomainPluginFactory: (store) => [
    createDemoCommerceCatalogPlugin(store),
  ],
);
```

The host helper creates `DemoCommerceCatalogReader`, which reads only
`plugin/andalus.commerce.catalog/` records and validates the fixture kind,
synthetic marker, identity and display fields before returning immutable
Catalog read models. It does not read the plugin manifest or other namespaces.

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
- fail-closed demo composition when the demo store is absent.

The demo reader is a read-only projection. It does not own Product, Pricing,
Inventory, customer identity, persistence, authorization or catalog writes.
