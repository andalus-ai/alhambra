# Commerce Catalog Duplicate Consolidation — M10

## Outcome

M10 removes the duplicated Catalog provider implementation while preserving
the historical import path for downstream legacy consumers.

- `catalog/states/catalog_provider.dart` is the canonical implementation.
- `catalog/states/ecommerce_catalog_provider.dart` is now a deprecated
  forwarding export of the canonical library.
- Provider names, runtime behavior, and the existing Product/Riverpod
  dependency are unchanged.

## Why this is deliberately narrow

The two files were verified byte-for-byte identical on the current
`main` branch before this change. The commerce migration guidance requires
keeping compatibility imports until the complete route/import graph and
regression coverage are available.

This change therefore consolidates implementation ownership without claiming
that the legacy Catalog implementation is ready to back the Alhambra plugin.
The existing Product provider still lacks a verified tenant/workspace-scoped
application query contract and combines Product and stock responsibilities.
The M4 host integration gate remains in force.

## Migration guidance

New and migrated legacy consumers should import:

```dart
import 'states/catalog_provider.dart';
```

Existing consumers of `ecommerce_catalog_provider.dart` continue to resolve
the same provider declarations through the forwarding export. Migrate those
imports incrementally when their owning routes/widgets are touched. Remove the
compatibility file only after a repository-wide import/export/route/deep-link
audit and compatibility tests prove it is unused.

## Ownership and security

This is a source consolidation, not a domain or service extraction:

- Product remains the owner of product master data.
- Catalog remains the owner of catalog presentation/query behavior.
- Pricing remains the owner of price truth.
- Supply Chain remains the owner of stock and availability truth.
- The legacy Riverpod provider is not an authorization boundary and must not
  be wired directly into the host-injected Catalog plugin reader.
- Tenant/workspace scope and product/channel visibility must be enforced by
  the trusted host service before data reaches the plugin.

## Validation

- Pre-change source comparison: both provider files had the same Git blob SHA.
- The compatibility path is retained as a forwarding export.
- Dart formatter, analyzer and tests were not run in this GitHub editing
  session. CI evidence is required before merge.
- The repository-wide package architecture guardrail has known unrelated
  legacy violations; this change does not suppress them.

## Deferred

- Complete consumer and route inventory for the legacy Catalog providers.
- Tenant/workspace-scoped Product/Catalog query service and host adapter.
- Migration of legacy Catalog routes to the compiled plugin.
- Removal of the deprecated compatibility import after migration evidence.
