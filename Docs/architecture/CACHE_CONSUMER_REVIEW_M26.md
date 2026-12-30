# Generic Cache Consumer Review (M26)

## Purpose

Record the source-level review performed against the M25 generated cache-consumer inventory and explain which candidates represent actual uses of the generic `alhambra_data` `Cache` contract.

This review is a bounded source inspection, not a Dart analyzer result or proof of all runtime registrations. The M25 inventory scanned 6,177 authored Dart files and reported 64 candidate files, 53 public cache-library import occurrences, 80 generic-symbol occurrences, 19 possible `.clear()` calls, and zero read errors. Those totals are lexical candidates, not counts of actual cache instances.

## Findings

### Confirmed generic cache API surfaces

- `packages/alhambra_data/lib/src/cache/cache.dart`: generic cache contract.
- `packages/alhambra_data/lib/src/cache/partitioned_cache.dart`: namespace-partitioned extension contract.
- `packages/alhambra_data/lib/src/cache/cache_namespace.dart`: scoped tenant/owner namespace facade.
- `packages/alhambra_data/lib/src/cache/cache_key_scope.dart`: non-invalidating capability key scope.
- `packages/alhambra_data/lib/src/cache/memory_cache.dart`: in-memory implementation.
- `packages/alhambra_data_sqlite/lib/src/sqlite3_cache.dart`: SQLite-backed implementation.
- `packages/alhambra_numou/lib/src/tenancy/numou_tenant_cache_lifecycle.dart`: tenant namespace invalidation adapter.

These package-owned implementations and their tests are not downstream application consumers.

### Reviewed candidates that are not generic Cache consumers

| Candidate | Source evidence | Classification |
| --- | --- | --- |
| `packages/alhambra_identity_oauth/lib/src/oauth_token_provider.dart` | Uses `SecureTokenStore` for token refresh and logout. | Authentication lifecycle; no generic `Cache` instance. |
| `packages/alhambra_identity_oauth/lib/src/secure_token_store.dart` | Uses `SecureStore.read/write/remove` with token keys. | Secure key-value storage, not generic `Cache`. |
| `packages/alhambra_network_dio/lib/src/dio_sse_client.dart` | `Cache-Control: no-cache` is an HTTP request header. | String-literal false positive. |
| `alhambra_app/lib/plugins/backend_monitor/services/update_manager_service.dart` | Candidate word occurs in descriptive release text (e.g. KV cache engine); service uses Riverpod provider and simulated update data. | String-literal false positive. |
| `alhambra_app/lib/plugins/backend_monitor/screens/backend_monitor_dialog.dart` | UI feature descriptions include cache terminology; no generic cache import or instance in reviewed source. | String/UI text candidate. |
| `modules/gallery/gallery/settings/settings_screen.dart` | Thumbnail cache controls are UI and gallery-bridge behavior; no generic `alhambra_data` cache dependency. | Domain-specific UI candidate, not generic Cache. |
| `packages/alhambra_plugin_host/lib/src/database_dashboard_preference_store.dart` | Uses the `Database` transaction/query contract and explicit tenant scope columns. | Dedicated persistence adapter, not generic `Cache`. |
| `packages/alhambra_data_file_local/lib/src/local_file_store.dart` | Implements `FileStore` using filesystem operations. | File storage, not generic `Cache`. |

The M25 `.clear()` candidates also require receiver-type review. For example, `SecureTokenStore.clear()` removes secure token keys and must not be treated as a cache invalidation call.

## M26 scanner correction

The lexical scanner previously matched cache-like identifiers inside Dart string literals, such as `Cache-Control` and descriptive text. M26 masks string literals before matching API identifiers and possible `.clear()` calls, while extracting import URIs from the comment-masked source first.

This reduces a known class of false positives but does not turn the scanner into a Dart AST/type checker. Interpolated expressions are masked as part of their containing string, and receiver types are not inferred. Generated sources, dynamic registration, conditional imports, reflection, and runtime reachability still require separate review.

## Tenant-safety decision

No reviewed downstream production consumer was established as a tenant-owned instance of the generic `Cache` API. Therefore M26 makes no mechanical migration to `CacheNamespace` or `CacheKeyScope`, and does not add a broad lint banning unscoped caches.

When a real tenant-owned cache consumer is identified, its composition must derive the tenant namespace from validated tenant context, inject capability-owned key scopes, and wire namespace invalidation to the same tenant lifecycle manager. Storage-specific authorization and server-side tenant enforcement remain independent requirements.

## Validation boundary

- M25 GitHub Actions run: cache inventory unit tests passed after M25 reordered them ahead of the package-boundary gate.
- The overall M25 workflow still failed at the separate package architecture baseline validation; this review does not claim that gate passed.
- M26 scanner regression tests are added in the associated pull request and await GitHub Actions validation.
