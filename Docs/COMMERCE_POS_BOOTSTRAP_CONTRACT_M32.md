# Commerce POS outbox bootstrap contract M32

## Decision

M32 adds the optional pure-Dart package `alhambra_commerce_pos_bootstrap`.
It defines the host boundary for atomic new-store reservation, durable bootstrap
journal state, compare-and-set revision fencing and a host-issued one-use
authorization capability.

It does not implement a database backend, lock, journal persistence, key
generation, native provider, cipher, encrypted snapshot adapter or production
activation. A contract implementation is not evidence that a concrete backend
meets its guarantees.

## Atomic inspection and reservation

The host backend must expose one indivisible `inspectAndReserveNewStore`
operation under an exclusive lock or equivalent serializable transaction. It
must inspect all available evidence before reserving:

- POS database and outbox records, including empty-but-existing databases;
- store manifest and bootstrap journal;
- legacy POS persistence and schema/version markers;
- restored/imported backup metadata and provenance;
- any prior store UUID, key metadata or pending bootstrap intent.

Only authoritative confirmation that no prior store/data exists may return a
reservation. The backend must atomically persist a random store UUID and
pending intent before returning its reservation and authorization.

Missing files, null reads, missing secure-storage entries, permission denial,
I/O errors, locks, malformed/unknown schemas and incomplete restore evidence
are `unknown` or failures, never `new`. Existing, legacy or restored stores
must not receive a new key through this path.

## Authorization

The authorization is a host-issued capability bound to trusted tenant/store
scope, store UUID and exact intent ID. Its implementation must atomically
consume the capability and durably record consumption. It must reject replay,
expiry, wrong scope, wrong store UUID and wrong intent. It is not serializable,
not a UI boolean, not a caller-supplied flag and not a substitute for the
durable journal.

No public API in this milestone generates or provisions a key. A future
provisioning operation must require successful consumption of this exact
capability and re-check the durable pending journal under the same trusted
scope.

## Journal and recovery

The journal carries scope, random store UUID, intent ID, monotonically
increasing revision, state and optional opaque key ID/version metadata. It
must never contain key bytes or customer PII.

Allowed forward path:

`uninitialized -> reservedNew -> keyCreatedPendingCommit -> ready`

Existing/unknown outcomes do not enter provisioning. Any interrupted or
inconsistent operation enters `recoveryRequired`; it must not restart with a
new UUID/key. A key-created/manifest-commit failure retains the pending intent
and blocks POS writes. Resume is allowed only for the exact same intent after
revalidating scope, UUID, key reference and journal revision.

Journal writes use atomic compare-and-set on revision. Stale writers must fail
without replacing the committed journal. Backend implementations must
preserve the previous durable value on write failure.

## Required backend conformance tests

- Two simultaneous first launches yield at most one reservation, store UUID
  and active intent.
- Existing database, empty existing database, legacy data, restored backup,
  existing manifest, malformed manifest and unknown schema never reserve new.
- Permission denied, I/O failure, locked database, unavailable secure storage
  and incomplete existence checks are unknown/fail-closed.
- Replayed, expired, wrong-scope, wrong-store and wrong-intent authorization
  are rejected, including simultaneous consumption attempts.
- Process termination after reservation, key creation and manifest write
  resumes only the exact intent or enters recovery.
- Key creation success followed by manifest commit failure never creates a
  replacement key.
- Concurrent journal updates with the same expected revision allow only one
  commit; stale revision cannot overwrite a newer state.
- Backup/restore and reinstall behavior is tested on Android/iOS devices before
  production use.

## Validation boundary

The package tests cover scope/journal input validation and the pure lifecycle
transition policy. They do not prove atomicity, durable storage, lock behavior,
single-use authorization, crash recovery, key provisioning, encryption,
platform behavior or backup/restore. Those require concrete host-backend and
device conformance suites.

No Flutter/Dart toolchain was available in the execution environment; tests,
formatter, analyzer, dependency resolution and platform builds were not run.
