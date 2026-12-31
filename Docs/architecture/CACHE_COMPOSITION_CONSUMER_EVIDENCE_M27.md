# Generic Cache composition and consumer evidence M27

## Decision

The current repository evidence does **not** justify migrating an application feature to CacheNamespace or CacheKeyScope, nor adding a blanket lint that bans unscoped Cache. The cache partitioning APIs remain opt-in infrastructure. There is no verified application/module call site constructing, injecting or consuming the generic Cache contract in the inspected source inventory.

This is a bounded source review, not a claim that runtime registrations through reflection, dynamic factories, conditional imports or generated code are impossible.

## Evidence reviewed

The latest main-branch cache inventory artifact reviewed for this milestone scanned 6,185 authored Dart files and produced 59 lexical candidates: 54 files imported the public alhambra_data library, 64 generic-cache symbol occurrences were found, 19 possible .clear() calls were recorded, and there were zero read errors. These are scanner counts, not counts of runtime cache instances or consumers.

The candidate set separates into:
- Cache API declarations and implementations in packages/alhambra_data.
- Tests exercising MemoryCache, CacheNamespace, CacheKeyScope, Sqlite3Cache and the Numou tenant lifecycle bridge.
- Adapter packages that import the broad alhambra_data umbrella for unrelated KeyValueStore, secure-store, local-record, database or offline-queue contracts.
- Host/example/module files with a public umbrella import but no generic cache symbol reference. An umbrella import alone is not evidence that a cache is instantiated or injected.

The inventory did not establish a host/module production file with a generic cache symbol reference. In particular, no application composition root or Riverpod provider was found wiring MemoryCache / Sqlite3Cache into a feature consumer. The app's ObjectBox session/transcript manager remains a separate persistence implementation with direct entity queries; a cache namespace facade would not add tenant predicates to those queries.

## Composition boundary map

| Layer | Verified role | M27 decision |
|---|---|---|
| packages/alhambra_data | Neutral Cache, PartitionedCache, CacheNamespace, CacheKeyScope, MemoryCache contracts/implementation. | Keep tenant identity out of this package. |
| packages/alhambra_data_sqlite | Optional Sqlite3Cache adapter over the existing SQLite database contract. | Keep adapter opt-in; do not invent a default singleton. |
| packages/alhambra_numou | NumouTenantCacheLifecycle invalidates one tenant namespace. | Keep as optional lifecycle bridge at host composition. |
| alhambra_app | No verified generic Cache injection path in the reviewed candidates; ObjectBox is independent. | Do not retrofit feature providers or infer tenant ownership. |
| examples / legacy modules | Umbrella imports are present, but candidate files have no generic cache symbol reference. | Treat as import noise pending typed source review, not consumers. |

## Required composition when a real consumer appears

1. The host chooses an explicit PartitionedCache adapter; no implicit process-global cache singleton is introduced.
2. The host obtains tenant identity only from the validated active NumouTenantContextManager, never from route/query/header/preferences.
3. The host creates one parent CacheNamespace for the tenant and backing adapter. The parent stays at the composition/lifecycle boundary.
4. Each capability receives only its stable CacheKeyScope view. It cannot clear the parent namespace or another capability's keys.
5. The same tenant context manager is wired to NumouTenantCacheLifecycle.invalidateTenant for switch/sign-out cleanup.
6. Global, device, demo-profile, principal, project and tenant data remain separate unless a dedicated owner defines a versioned composite partition.
7. Tests cover tenant switch, sign-out, stale async work, failure, adapter reopen/restart and preservation of global/other-tenant data.

Cache invalidation is not authorization and does not cancel server-side effects.

## Scanner evidence classification (M27)

The inventory now emits two independent hints per candidate:
- evidenceClass=symbol-reference: one or more generic cache API identifiers appear in code after comments and string literals are masked.
- evidenceClass=import-only: a cache package import exists but no generic cache API identifier appears in code.

It also records a coarse sourceKind (test, cache-core, host-or-module or package-source) and summary counts. These labels help prioritize manual review; they do not resolve aliases, static receiver types, constructor injection, provider registrations, dynamic dispatch or runtime reachability. A symbol reference is still not proof of a consumer.

## CI baseline note

The M26 workflow did execute the cache scanner and uploaded its artifact. The package architecture job failed on existing stale dependency-baseline entries (not cache isolation), including legacy Project kaysir/dependency declarations and other package-boundary drift. Documentation Governance also failed on numerous broken links in Docs/README.md. These gates remain required; M27 does not suppress or weaken them.

## Next acceptance gate

Do not migrate a production cache consumer until a concrete host composition path, trusted owner identity, adapter durability/invalidation behavior, legacy-key migration and cross-tenant isolation tests are identified. If a future scanner candidate has symbol references outside tests and cache-core packages, inspect its constructor and DI path before deciding whether it is a real consumer.
