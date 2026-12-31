# POS bootstrap evidence bridge M39

## Decision

M39 connects the optional Sembast POS snapshot adapter to the existing
alhambra_commerce_pos_bootstrap evidence vocabulary. It adds
inspectOutboxRecordsEvidence(), which performs one snapshot-presence
inspection and maps the result to exactly one M34 observation:

| Snapshot result | Evidence kind | Evidence status |
|---|---|---|
| Successful missing-record lookup | outboxRecords | absent |
| Readable map, including empty map | outboxRecords | present |
| Read/type/conversion failure | outboxRecords | unknown |

No parallel classifier or evidence enum is introduced.

## Boundary and safety

- This method reports only the outbox snapshot observation. It does not inspect
  database existence, manifest, journal, legacy persistence, schema markers,
  restored-backup provenance or prior store/key metadata.
- A missing outbox snapshot is not proof of a new store.
- A present empty snapshot is positive evidence that the store has prior
  persistence state.
- An unknown inspection remains unknown and must not be converted to absence.
- The host must combine this observation with every other required M34
  category. Missing or duplicate categories remain rejected by the existing
  inventory contract.
- The adapter does not acquire a shared lock, create a serializable
  transaction across evidence sources, or set the host's atomicity attestation.
  The host must leave inspectionWasAtomic false unless that complete
  cross-source boundary is independently verified.
- No concrete POSOutboxBootstrapBackend, authorization issuer/consumer,
  key provisioning, encryption, LocalDB migration or production activation is
  implemented. The Sembast adapter remains optional and plaintext.

## Tests and validation

Added adapter tests for absent, present-empty and unreadable mapping into the
shared evidence contract. Existing snapshot and recovery tests remain intact.

Dart tests, formatter, analyzer, dependency resolution and Android/iOS
integration were not run in this environment. These tests are authored
regression coverage, not execution evidence.

## Next gate

A real host coordinator still requires a verified persistence owner and one
atomic boundary spanning every M34 source. Do not compose independent reads
and a final journal compare-and-set and describe the sequence as atomic.
