# alhambra_data_sqlite package instructions

These rules supplement the repository root `AGENTS.md`.

- Keep this package as an optional implementation of the shared `alhambra_data` contracts; do not create parallel database interfaces.
- Serialize all operations on a single SQLite connection. A transaction callback must receive a transaction-scoped handle that cannot be used after callback completion.
- Never expose the raw SQLite connection or transaction object to package consumers.
- Use `BEGIN IMMEDIATE` for write transactions and preserve the original operation error if rollback fails; dispose an uncertain connection after rollback failure.
- Do not claim cross-connection, cross-process or cross-device atomicity from a per-instance operation queue.
- Keep SQL parameter binding explicit and reject missing named parameters rather than silently binding null.
- Run formatting, static analysis and the complete package test suite. Do not infer Android/iOS/Web support from Dart VM tests.
- Any mobile or Web backend must be a separate, explicitly supported implementation with platform-specific build and lifecycle evidence.
