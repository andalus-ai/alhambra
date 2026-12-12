# Alhambra Commerce Catalog Plugin

A compiled, trusted Dart plugin vertical slice that contributes a read-only
Catalog view to Alhambra through `AlhambraPlugin` and `PluginContext`.

## Run checks

From this directory:

```sh
flutter pub get
flutter analyze
flutter test
```

## Host integration

Construct the plugin in the host composition root and inject a
`CommerceCatalogReader` backed by the host's authorized Product/Catalog query
service:

```dart
final catalogReader = CommerceCatalogReaderAdapter(
  query: ({required limit}) => productCatalogQueries.readVisibleProducts(
    limit: limit,
    access: hostAccessContext,
  ),
);
final plugin = CommerceCatalogPlugin(reader: catalogReader);
await pluginManager.activate(plugin);
```

The reader must enforce tenant/workspace visibility and authorization. The
plugin receives only a read model and has no direct access to repositories,
database connections, Product internals or legacy app state.

## Ownership

- Product owns product identity, SKU and variant master data.
- Catalog owns channel-facing product listing/projection.
- Pricing owns price calculation and policy; the host supplies a formatted
  price label.
- Supply Chain owns stock and availability truth; the host supplies the
  availability projection.
- Identity/Customer owns customer identity and access context.
- Commerce owns the presentation contribution and catalog browsing workflow.

This is a starter vertical slice, not a complete catalog administration,
pricing, cart, checkout or POS implementation.
