# Commerce POS Sembast presence-aware adapter M38

## Change

M38 implements the M36 optional presence-inspection contract in
`SembastPOSOrderSaveOutboxSnapshotStore`.

- A successful lookup with no record returns `Absent`.
- A readable map returns `Present`, including an empty map.
- A read/type/conversion error returns `Unknown`.
- Existing `read()` and `write()` behavior remains available.
- The adapter still accepts a host-owned Sembast `Database` handle and does
  not own path, lifecycle, encryption, backup or restore.

## Safety boundary

Presence is scoped to the configured outbox snapshot record only. It does not
prove the entire POS store is new and must not be used alone for bootstrap.
The host still needs M34's complete evidence inventory and M35's reservation
boundary under one independently verified atomic coordination domain.

The adapter is plaintext. Presence inspection does not add encryption,
durability, cross-process locking, crash recovery or backup guarantees.
Unknown, corrupt or unreadable state must remain fail-closed; callers must not
replace it with an empty outbox or initialize a new store.

## Tests added

The file-backed VM suite now checks:

- absent record -> `Absent`;
- present empty map -> `Present({})`;
- present non-empty map -> `Present(snapshot)`;
- incompatible raw record value -> `Unknown`;
- existing snapshot round-trip, reopen, write-failure preservation,
  overlapping writes and unsupported-schema retention.

## Validation

The tests are authored but were not executed in this environment. Dart
formatting, analyzer, dependency resolution and Android/iOS integration tests
were not run. The test suite uses Sembast's file-backed VM factory and does not
claim mobile or production-encryption evidence.
