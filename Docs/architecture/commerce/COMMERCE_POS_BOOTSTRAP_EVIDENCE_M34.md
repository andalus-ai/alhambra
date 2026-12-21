# Commerce POS bootstrap evidence policy M34

## Decision

M34 adds a pure-Dart evidence inventory and deterministic classification policy
to the existing optional `alhambra_commerce_pos_bootstrap` package. It does
not add another persistence package or claim that the current Sembast journal
adapter can inspect every source.

A store is classified as new only when all required evidence categories have
an authoritative `absent` observation and the host attests that the complete
inspection occurred under one exclusive lock or equivalent serializable
transaction. Missing categories, unknown observations and non-atomic
inspection classify as `unknown`. Any positive evidence classifies as
`existingStore`, which is always safe against accidental re-provisioning.

## Required evidence inventory

The policy requires one observation for each category:

- POS database, including an existing but empty database;
- POS outbox records;
- store manifest;
- bootstrap journal;
- legacy POS persistence;
- schema/version markers;
- restored/imported backup provenance;
- prior store UUID or key metadata.

The categories are deliberately exhaustive for this contract version.
Adding a new persistence location or restore mechanism requires extending the
inventory before that source can be enabled for production bootstrap.

## Classification rules

| Evidence | Classification |
| --- | --- |
| Any authoritative source reports present | `existingStore` |
| One or more categories missing | `unknown` |
| Any category reports unknown | `unknown` |
| Inspection was not atomic | `unknown` |
| Every category reports absent under the host atomic boundary | `newStore` |

A present database is existing evidence even if it contains no rows. Permission
denial, I/O failure, unavailable secure storage, malformed/unknown schema,
incomplete restore provenance and null/unavailable reads must be represented as
`unknown`, not absent.

The `inspectionWasAtomic` property is a host attestation, not a lock or
transaction implementation. The classifier cannot verify the host's claim.
A backend must inspect every source and reserve the store UUID plus pending
intent in the same atomic boundary. If it cannot include legacy files,
external manifests or restore provenance in that boundary, it must return
unknown and must not issue authorization.

## Authorization and concurrency boundary

M34 intentionally does not implement an authorization issuer, token format,
token hashing, expiry clock, durable consumption record or concurrency lock.
The M32 `POSOutboxNewStoreAuthorization` remains an interface contract only.
A future implementation must be host-issued, opaque, bound to exact trusted
tenant/store scope, store UUID and intent, and consumed exactly once in the
same durable transaction that fences the bootstrap intent. Replay, expiry,
scope/store/intent mismatch and simultaneous consumption must fail closed.

The existing M33 Sembast adapter persists the journal only. Its transaction
domain does not include legacy files, backup provenance, native key stores or
external manifests. It therefore cannot satisfy the complete evidence
boundary by itself.

## Safety and scope

- No key generation, key migration, key rotation or deletion.
- No cipher, native platform channel or encrypted snapshot adapter.
- No change to persisted POS snapshot or journal formats.
- No production activation or plaintext fallback.
- Existing Sembast POS snapshot storage remains plaintext and not approved for
  production sales/customer data.

## Tests and validation

Package tests cover complete all-absent classification, missing evidence,
unknown evidence, non-atomic inspection, positive restore/database evidence
and duplicate categories. They are pure policy tests; they do not prove a
concrete host lock, transaction, durable authorization consumption, crash
recovery, device behavior or backup/restore correctness.

Dart/Flutter tooling was unavailable in the editing environment. Package
tests, formatter, analyzer, dependency resolution and native builds were not
run.

## Next gate

M35 should only implement a concrete host coordinator after identifying a
single transaction/lock boundary that can include the database, manifest,
legacy persistence and restore provenance. Then implement a host-only
single-use authorization issuer/consumer with durable atomic consumption and
test replay, expiry, wrong scope/store/intent, simultaneous consumers,
interrupted reservation and restore scenarios. Until then, key provisioning
stays disabled.
