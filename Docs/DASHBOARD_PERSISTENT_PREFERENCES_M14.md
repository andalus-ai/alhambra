# Dashboard persistent preferences M14 — storage capability audit

## Decision

Do not add a new preference backend in this milestone. The existing Alhambra data packages provide useful persistence adapters, but none currently establishes a supported, production-tested Flutter Android/iOS/desktop/Web implementation of the M12 compare-and-set contract.

M14 records the verified capability boundaries and defines the acceptance contract for the next adapter. This is an evidence and architecture milestone, not a claim that cross-platform durability is already implemented.

## Existing backend inventory

| Package | Current contract | Verified implementation boundary | Dashboard preference suitability |
|---|---|---|---|
| `alhambra_data_prefs` | `KeyValueStore` | Flutter SharedPreferences wrapper | Not sufficient for atomic compare-and-set; it only exposes read/write/remove. |
| `alhambra_data_sembast` | `KeyValueStore`, local stores and offline queue | Uses `sembast_io` / `databaseFactoryIo` for file-backed storage and a memory factory for tests | Candidate for VM/mobile investigation, but its current adapter does not implement the relational `Database` transaction port or the dashboard CAS contract. No Web claim. |
| `alhambra_data_sqlite` | `Database` and `DatabaseTransaction`, plus queue/local stores | `sqlite3` implementation; package manifest documents macOS, Linux, Windows and server environments | M13 adapter uses this SQL contract. Current package documentation does not establish Android/iOS/Web support. |
| `InMemoryDatabase` / `InMemoryKeyValueStore` | Test/reference contracts | Process memory only | Tests only; never durable or cross-process safe. |

The package inventory is based on the current source and manifests. A platform being technically possible through an upstream dependency is not equivalent to an Alhambra-supported and tested platform.

## M13 implementation boundary

`SqliteDashboardPreferenceStore` is a host adapter using the existing `alhambra_data.Database` transaction contract and SQLite SQL semantics. It implements create-only writes and revision-conditional updates.

The generic `Database` interface promises a transaction callback but does not itself specify isolation level, durability, crash recovery, multi-process coordination or platform guarantees. Those are backend conformance obligations. The current `Sqlite3Database` implementation wraps synchronous `sqlite3`, opens file or in-memory databases, and uses a transaction around the callback. The M13 in-memory test proves SQL behavior for that test process; it does not prove device durability or concurrent multi-process safety.

## Required backend capability contract

A backend may be selected for dashboard preferences only when its implementation and tests demonstrate all of the following:

1. **Atomic create-if-absent** — two competing first writes cannot both report success.
2. **Atomic compare-and-set** — update succeeds only when the stored opaque revision equals the caller's expected revision.
3. **Authoritative conflict result** — a rejected write returns the latest snapshot (or null for a losing create) without overwriting it.
4. **Transaction semantics** — mutation and authoritative reread occur in one transaction with documented isolation behavior.
5. **Durability** — successful commits survive process restart and the supported app lifecycle.
6. **Concurrency** — concurrent writers, including multiple connections/processes where supported, are tested.
7. **Partition safety** — product, dashboard, tenant, scope type and scope ID are part of the storage key.
8. **Migration safety** — schema upgrades are explicit, ordered, recoverable and non-destructive; unknown future versions fail closed.
9. **Platform evidence** — Android, iOS, desktop and Web are separately built and tested before each is advertised.
10. **Failure behavior** — unavailable storage, quota exhaustion, corruption and interrupted writes surface typed failures; they do not silently fall back to volatile storage.

## Platform strategy

| Target | Preferred investigation | Release gate |
|---|---|---|
| Android | Existing SQLite adapter or a mobile-capable transactional backend | Android build plus device/emulator restart, migration and competing-writer tests |
| iOS | Same contract, with platform-specific database packaging and file lifecycle review | iOS build plus simulator/device restart, migration and competing-writer tests |
| Desktop | Existing `alhambra_data_sqlite` is the initial candidate | Windows, macOS and Linux builds/tests separately; file locking and restart recovery |
| Web | A browser-native transactional backend (for example IndexedDB) must be evaluated independently | Chrome/Web build, transaction race tests, reload recovery and quota/error tests |

This table is a work plan, not a statement that any target currently passes. Do not force Web support through a VM-only SQLite or Sembast I/O implementation. Do not use SharedPreferences as a transactional fallback.

## Architecture rules

- Keep `DashboardPreferenceStore` and its scope/revision semantics in `alhambra_plugin_host`; keep UI, plugin API and runtime storage-agnostic.
- Reuse `alhambra_data` contracts where they accurately express the required guarantees. Extend the shared contract only if a backend-neutral capability is genuinely missing; do not add a dashboard-specific second database API.
- Keep backend packages optional. Product hosts select a backend at the composition root and supply the already trusted scope.
- Do not store credentials, authorization grants, widget payloads, analytics results or executable plugin data in layout preferences.
- A persistent key-value write is not compare-and-set. A process-local mutex is not a substitute for cross-process atomicity.
- If a platform has no qualified backend, report that preference persistence is unsupported there; do not silently downgrade to last-write-wins or memory.

## Next milestone

M15 should select one concrete platform path based on repository backend readiness. Prefer completing and verifying the existing SQLite path on Android/iOS before introducing another abstraction, while treating Web as a separate IndexedDB investigation. Add adapters only after their transaction and durability semantics are proven by conformance tests.

## Validation status

This document is a source/manifest audit. It does not change runtime code and does not claim platform builds, device tests, browser tests or durable concurrent-writer tests have passed.
