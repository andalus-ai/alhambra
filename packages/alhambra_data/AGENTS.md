# alhambra_data contributor guidance

Read the repository root `AGENTS.md` and the required architecture,
engineering and security guidance before changing this package.

## Cache ownership

- Keep `Cache`, `PartitionedCache`, `CacheNamespace` and
  `CacheKeyScope` generic; this package must not depend on Numou identity or
  tenant lifecycle.
- Use `CacheNamespace` only with an explicit stable ownership partition and a
  `PartitionedCache` adapter. Its `clear()` invalidates that entire partition.
- Use a unique `CacheKeyScope` for each capability sharing a partition.
  Feature-level services should receive the scoped view, not the parent
  `CacheNamespace` or global cache.
- Never use global `Cache.clear()` to implement tenant, user, project or
  capability lifecycle cleanup.
- Scope identifiers are local partition metadata, not authorization,
  encryption, membership proof or secret storage.
- Do not retrofit KeyValueStore, dedicated profile stores, outbox snapshots or
  application-specific persistence as Cache without an explicit contract and
  compatibility plan.
- Before migrating a consumer, classify its owner, trace every call site,
  establish trusted partition identity, define persisted-key migration and
  test cross-partition isolation and lifecycle races.
- Do not add a lint banning unscoped cache use until global and tenant-owned
  consumers have been inventoried and the rule can avoid false positives.

## Verification

Run package formatting, analysis and tests, then the repository architecture
and documentation validators applicable to the change. Report exact commands
and outcomes; never claim checks passed if they were queued, skipped or failed.
