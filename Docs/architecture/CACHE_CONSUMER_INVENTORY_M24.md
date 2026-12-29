# Generic cache consumer inventory M24

## Purpose

M23 established a repository tree census and directly inspected the generic cache contracts and selected persistence surfaces. M24 adds a repeatable source-level lexical census to the existing package-architecture CI workflow so future changes produce inspectable evidence from a full checkout.

## Scanner and CI artifact

The scanner is `scripts/architecture/cache_consumer_inventory.py`. Its unit tests are in `scripts/architecture/test_cache_consumer_inventory.py`. The package-architecture workflow runs those tests and emits the following artifact:

- `alhambra-cache-consumer-inventory`
  - `cache-consumer-inventory.json` — deterministic machine-readable candidate list, owner classification, symbol line references and summary.
  - `cache-consumer-inventory.md` — human-readable report.

The scanner searches authored Dart source for the public `alhambra_data` import, internal `alhambra_data/src/cache/` imports and references to `Cache`, `PartitionedCache`, `CacheNamespace`, `CacheKeyScope`, `MemoryCache`, `Sqlite3Cache` and `NumouTenantCacheLifecycle`. It also records possible `.clear()` calls in candidate files for manual receiver-type review.

## Boundaries

This is lexical evidence, not a Dart AST, analyzer, type checker, runtime call graph or proof that a call is reachable. It does not infer constructor injection, static receiver types, DI registrations, conditional-import resolution, reflection, dynamic registrations or complete data ownership. Comments are masked before scanning; quoted strings are preserved. Generated Dart files ending in `.g.dart` or `.freezed.dart`, and tool/build directories, are excluded to reduce generated noise. Those excluded sources may still warrant separate review where generated code contains hand-maintained integration behavior.

A symbol occurrence can be a declaration, import/exported API mention, test, comment-free documentation string, or actual consumer. A possible `.clear()` may be unrelated to Cache. Every candidate requires source review before migration decisions.

## Adoption and safety decision

Do not introduce a broad lint or migrate a store merely because this report finds a symbol. For each candidate, inspect imports and aliases, public exports, constructors, composition roots, every read/write/remove/clear path, background jobs and tests. Classify trusted ownership as global, device, demo-profile, principal, project, tenant or capability. Use `CacheNamespace` only with a trusted partition ID and `PartitionedCache`; pass `CacheKeyScope` to capability services instead of exposing the parent namespace.

Dedicated KeyValueStore, POS outbox, Hive demo and ObjectBox persistence remain separate contracts unless an explicit ownership and migration design proves otherwise.

## Validation

The scanner's Python unit tests run in the package-architecture workflow. The generated JSON/Markdown artifact is uploaded even when the architecture job later fails, using an `always()` diagnostic step. No Dart/Flutter behavior is changed by this milestone.
