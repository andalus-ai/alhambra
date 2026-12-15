# M3-C — Exact Money journal contract

**Status:** Additive implementation. Legacy JournalDraft, LedgerPosting and their JSON formats remain unchanged.

## Decision

Accounting now has an exact-money journal draft contract built on the existing shared ky_money package. It does not create a second Money type and does not change ky_money ownership.

## Implemented boundary

- ExactJournalLineDraft stores a Money amount, not double.
- ExactJournalDraft requires at least two lines, stable journal metadata and one currency across all lines.
- Debit and credit totals use exact Money addition; balancing is exact equality with no tolerance.
- Versioned JSON uses schemaVersion 1 and the canonical ky_money coefficient-string/scale representation.
- Unknown journal sides/sources, unsupported schema versions, mixed currencies and floating-point Money coefficients fail closed.
- Line order is preserved because it is meaningful journal data.

## Compatibility

Legacy JournalLineDraft and LedgerPostingLine remain readable/writable for existing consumers. They still use double and must not be used as authoritative inputs for newly enabled posting. No legacy payload is silently upgraded: a migration must establish currency, scale, rounding policy and provenance from trusted source data.

## Deliberate non-goals

This milestone does not yet replace the legacy LedgerPosting persistence port or SQLite JSON schema; calculate or persist canonical SHA-256 fingerprints; infer currency from locale or account display settings; convert old double amounts to Money; or enable production posting.

## Next gates

1. Add an exact-money immutable posted-ledger record and extend persistence ports/adapters with a versioned payload discriminator.
2. Add canonical byte encoding and a cryptographic content fingerprint; exclude volatile fields such as generated posting IDs and timestamps.
3. Add same-source/same-fingerprint replay and changed-payload conflict behavior in the posting application service.
4. Add SQLite round-trip, rollback, restart and concurrent replay tests for exact-money postings.
5. Audit persisted legacy data and consumers before deprecating old constructors or JSON shapes.
