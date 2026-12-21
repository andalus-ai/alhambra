# M3-I — Strict financial-period snapshot import

## Goal

Create a loss-aware decoder for the existing financial-period snapshot before any future migration into a shared transactional persistence session.

The current host hydration path remains backward-compatible. This milestone adds an explicit strict import API; it does not silently switch existing installations to stricter parsing.

## Implementation

`FinancialPeriodCloseRepositorySnapshot.fromJsonStrict` is the migration/import entry point.

It requires:

- `schemaVersion == 1`;
- a records object and an auditEvents array;
- string map keys and object values;
- record map keys matching each record's `periodKey`;
- non-empty period keys/labels, recognized `open` / `closed` / `reopened` states, and a valid persisted `reportGeneratedAt`;
- valid ISO-8601 timestamps and non-reversed period boundaries;
- finite checklist ratios and non-negative integer blocker counts;
- complete audit identity, actor, action and occurrence timestamp;
- recognized `closed` / `reopened` audit actions.

Any malformed record or event rejects the complete strict decode with a `FormatException`. The decoder does not skip malformed entries, default unknown enum values to open/closed, or generate replacement timestamps.

## Compatibility boundary

The existing `fromJson` factory remains the compatibility decoder used by `LocalFinancialPeriodCloseRepository.hydrate`. It is intentionally not replaced until host snapshots, backup copies, and deployed consumers are inventoried. This means strict validation is available for migration tooling and conformance tests, but it is not yet a production migration or a durable storage implementation.

Do not treat successful strict decoding as proof of tenant/company identity: the current snapshot's scope is supplied by the host storage adapter, not encoded into each period record. The eventual migration must bind each snapshot to authenticated tenant and legal-entity context before import.

## Tests

The new strict-decoder tests cover:

- version 1 round-trip;
- missing/unsupported schema version;
- missing collections and malformed record values;
- key/record identity mismatch;
- unknown period status and missing generated timestamp;
- reversed boundaries and invalid timestamps;
- malformed audit events and unknown actions;
- non-finite ratios and negative blocker counts;
- preservation of the legacy decoder behavior.

## Not in scope

- No SQLite CoA or period tables are added.
- No changes to the persisted snapshot key or schema version.
- No automatic migration, dual-write, or destructive rewrite.
- No changes to the legacy decoder's deployed behavior.
- No claim that period close and exact posting share a transaction.
- No change to M3-G's fail-closed posting-context requirement.

## Next gate

Locate and integrate the real host implementation of `FinanceSnapshotStorage`. Then add a shared persistence session used by the canonical CoA and period write paths and exact posting. Only after that can the exact SQLite transaction safely implement `ExactPostingContextTransaction` and pass concurrent close/post, rollback, restart and tenant/company isolation tests.
