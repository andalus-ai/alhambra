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
  query: (request) => productCatalogQueries.readVisibleProducts(
    request: request,
    access: hostAccessContext,
  ),
);
final plugin = CommerceCatalogPlugin(reader: catalogReader);
await pluginManager.activate(plugin);
```

The host query service must derive principal and tenant/workspace scope from
trusted authenticated context, enforce channel publication and authorization,
and apply filters and pagination before returning results. Request filters and
opaque cursors are not authorization inputs. The plugin receives only immutable
read projections; it has no direct access to repositories, database
connections, Product aggregates or legacy app state.

The query service composes fields from their owners: Product master data,
Pricing display values and Supply Chain availability. The plugin does not
calculate prices or infer stock truth.

## Query contract

- `CommerceCatalogPageRequest` supports bounded `limit`, optional
  `searchTerm`, optional `categoryId` and an opaque `cursor`.
- `CommerceCatalogPage` returns immutable items and an optional opaque
  `nextCursor`.
- The adapter trims filters, rejects blank filters/cursors and enforces the
  maximum page size (100), response size and unique stable product IDs.
- Cursor signing, query binding, tenant binding, expiry and authorization
  are responsibilities of the host query service. The plugin must not decode
  or manufacture cursor tokens.
- Channel selection is resolved and authorized by the host. A caller-supplied
  channel identifier must never widen visibility.

## Demo fixtures

The plugin also implements `DemoDataContributor`. Its three deterministic
catalog fixtures are synthetic Product/Catalog read-model projections. The
host can seed them only when this plugin is explicitly selected for a demo
profile. The host owns the demo store and maps namespaced fixture records into
the host's demo query adapter. Increment `demoDataSchemaVersion` when the
serialized fixture shape changes. Do not reuse these records in staging or
production.

## Ownership

- Product owns product identity, SKU and variant master data.
- Catalog owns channel-facing publication, listing and browsing projections.
- Pricing owns price calculation and policy; the host supplies a formatted
  price label.
- Supply Chain owns stock and availability truth; the host supplies the
  availability projection.
- Identity/Security and the host own authenticated access context.
- Commerce owns the presentation contribution and catalog browsing workflow.

This is a starter vertical slice, not a complete catalog administration,
product master, pricing, cart, checkout or POS implementation. No production
Product/Catalog application query service is claimed by this example.
