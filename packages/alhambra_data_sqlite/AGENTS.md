# alhambra_data_sqlite package instructions

These rules supplement the repository root `AGENTS.md`.

- Keep this package as an optional implementation of the shared `alhambra_data` contracts; do not create parallel database interfaces.
- Serialize all operations on a single SQLite connection. A transaction callback must receive a transaction-scoped handle that cannot be used after callback completion.
- Never expose the raw SQLite connection or transaction object to package consumers.
- Use `BEGIN IMMEDIATE` for write transactions and preserve the original operation error if rollback fails; dispose an uncertain connection after rollback failure.
- Do not claim cross-connection, cross-process or cross-device atomicity from a per-instance operation queue.
- Keep SQL parameter binding explicit and reject missing named parameters rather than silently binding null.
- Scope every LocalRecord lookup, update and deletion by the full composite identity, including the encoded organization scope.
- Keep the local-record scope migration transactional and idempotent. Do not change its marker or reinterpret legacy `_` rows without an explicit recovery strategy.
- Tenant-facing pending-record queries must filter by organization. Keep unscoped enumeration clearly marked as a trusted global-coordinator API.
- Cache adapters must implement the shared `PartitionedCache` contract; scoped clear must be a durable SQL predicate, never a process-local key registry or global clear fallback.
- Cache value serialization must be explicit through `CacheValueCodec`; document supported types and propagate codec errors. Do not silently stringify arbitrary objects.
- Keep cache global scope disjoint from every namespace and use collision-free namespace encoding. Treat namespace IDs as partition metadata, not authorization or encryption.
- Persist TTL with an unambiguous UTC numeric timestamp; expired values must never be returned.
- Never silently fall back to preferences or in-memory storage after SQLite initialization or write failures.
- Run formatting, static analysis and the complete package test suite. Do not infer Android/iOS/Web support from Dart VM tests.
- Any mobile or Web backend must be a separate, explicitly supported implementation with platform-specific build and lifecycle evidence.

## Platform adapter boundaries

- Keep this package as the pure-Dart/FFI SQLite implementation for its documented targets; do not imply Android/iOS support from the shared `Database` contract.
- A Flutter plugin-backed mobile implementation belongs in a separate optional package (proposed: `alhambra_data_sqflite`) and must implement the existing `alhambra_data.Database` contract.
- Never add Flutter or mobile plugin dependencies to `alhambra_data` or this package merely to expand platform support.
- Do not make a platform adapter a transitive dependency of plugin API, runtime, or UI packages.
- Mobile support requires Android and iOS build plus device/emulator lifecycle, restart durability, migration, and competing-connection evidence independently for each platform.
- An instance-local operation queue is not a cross-connection or cross-process lock. Test competing writers through separate connections when the guarantee is required.
- Do not silently fall back to SharedPreferences or in-memory storage after SQLite initialization or write failures.
