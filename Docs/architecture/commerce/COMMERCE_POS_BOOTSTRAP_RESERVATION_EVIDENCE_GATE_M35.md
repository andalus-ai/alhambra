# Commerce POS bootstrap reservation evidence gate M35

## Decision

M35 strengthens the bootstrap API so a backend cannot construct a
`POSOutboxBootstrapReserved` result without attaching a complete evidence
inventory that classifies as `newStore`. The reservation constructor also
requires the authorization's tenant/store scope, store UUID and intent ID to
match the journal exactly, and requires the journal to be in `reservedNew`.

This is a type/API enforcement step. It is not a concrete host coordinator,
lock, evidence reader, authorization issuer or durable authorization consumer.
The host's `inspectionWasAtomic` remains an attestation and must not be
mistaken for an implemented concurrency primitive.

## Repository audit findings

The current checked-in source does not provide a transaction boundary capable
of covering every required evidence source:

1. **POS outbox host composition** — the POS repository consumes a
   host-injected `POSOrderSaveOutboxSnapshotStore`; the provider fails closed
   when no adapter is configured. The existing host storage test exercises
   `MemoryPOSOrderSaveOutboxSnapshotStore`, not a production database or
   bootstrap transaction.
2. **Missing snapshot versus evidence** — `POSOrderSaveOutboxRepository.load()`
   maps a null snapshot to an empty domain outbox. That is a repository load
   convenience, not authoritative new-store proof. A bootstrap evidence reader
   must preserve the distinction between absent storage, existing empty
   database, unavailable read and failed read.
3. **Sembast snapshot and journal** — optional adapters persist the outbox
   snapshot and bootstrap journal in caller-owned Sembast Database handles.
   Each operation has a transaction in that database domain. The journal
   adapter explicitly does not inspect legacy LocalDB, external manifests,
   backup provenance or native key stores and does not claim cross-process
   locking or crash/backup durability.
4. **Legacy LocalDB** — the M13 audit found the LocalDB implementation and
   `kaysir` dependency absent from the checked-in standalone host package
   graph. The actual database format, encryption/KDF, sharing scope, migration
   API, backup format and rollback semantics therefore remain unverified.
5. **Backup and restore** — the generic installation backup contract defines
   coordinated plugin-installation recovery components, not a POS database
   inventory or proof that POS legacy files, outbox, secure key metadata and
   manifests belong to one consistent recovery point.
6. **Native key store** — M29/M30 define a proposed native key-reference
   lifecycle but no native key provider or host evidence reader is implemented.

Consequently, the repository cannot honestly implement
`inspectAndReserveNewStore` as a concrete production backend yet. Combining
the current Sembast journal transaction with separate filesystem/secure-store
reads would introduce a time-of-check/time-of-use race and would not meet the
M34 atomic evidence requirement.

## API changes

`POSOutboxBootstrapReserved` now requires:

- the complete M34 evidence inventory;
- an inventory classification of `newStore` (complete categories, all
  authoritatively absent, and atomicity attested);
- a journal in `reservedNew`;
- authorization bound to the exact journal scope, store UUID and intent.

Construction rejects missing/unknown/positive/non-atomic evidence, mismatched
authorization identity and an incorrect journal state. This prevents
incomplete evidence from being accidentally passed through the normal
reservation result type.

The constructor cannot verify that the host's atomicity attestation is true.
Only a concrete backend implementation audit and concurrency/recovery tests
can establish that guarantee.

## Required host transaction design before implementation

A future host coordinator must identify one enforceable exclusion boundary
covering:

- the database file and all POS outbox/order records;
- existing-but-empty database identity and schema markers;
- the bootstrap journal and store manifest;
- every legacy POS/LocalDB location and all other consumers of shared storage;
- imported/restored backup markers and provenance;
- native secure-key metadata and key-reference state.

If any source cannot participate in the same atomic boundary, the host must
return `unknown` and must not issue authorization. Do not substitute a
sequence of independent reads plus a final journal CAS.

The host must also provide durable, single-use authorization consumption
within that same fenced bootstrap intent. Expiry, replay, wrong tenant/store,
wrong store UUID, wrong intent, concurrent consumption and interrupted commit
must all fail closed. No token format, hashing scheme or time source is
selected in M35.

## Safety boundaries

- No key generation, key rotation, migration or deletion.
- No cipher, native platform channel or encrypted snapshot adapter.
- No plaintext fallback or production Sembast activation.
- No changes to persisted POS snapshot or journal formats.
- No assertion of cross-process atomicity, process-kill durability or
  backup/restore consistency.

## Tests and validation

New package tests verify that the reservation result rejects incomplete,
unknown, positive and non-atomic evidence; mismatched authorization scope,
store UUID or intent; and a journal not in `reservedNew`. A valid complete
all-absent reservation remains constructible.

Dart/Flutter tooling was unavailable in the editing environment. Package
tests, formatter, analyzer, dependency resolution, native builds, device tests
and crash/restore drills were not run.

## Next gate

M36 should begin with the owning host application's actual LocalDB source,
version/lockfile and supported database lifecycle/locking API. Without that
dependency and a verified way to coordinate database, manifest, legacy and
restore evidence, do not implement a concrete backend or enable key
provisioning. If the host can supply a single atomic database identity and
manifest transaction, implement and test that boundary first, then add durable
single-use authorization consumption and process-interruption/restore drills.
