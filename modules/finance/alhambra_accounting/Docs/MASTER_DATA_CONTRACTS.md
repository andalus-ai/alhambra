# Accounting master-data contracts (M3-K5)

## Ownership

The Flutter-independent `alhambra_accounting` package now owns the pure
Chart of Accounts record and configuration validator, plus the financial
period definition and lifecycle value object.

- CoA account type, normal balance, report section and cash-flow classification
  are domain concepts; display labels remain convenience metadata.
- Account code uniqueness, parent integrity and entity scoping must be enforced
  by the repository transaction, not by an in-memory validator alone.
- Period boundaries are inclusive calendar dates. Convert timestamps to the
  legal entity's accounting timezone before constructing a period.
- Period overlap validation must run within one legal-entity scope.
- Closing/reopening the authoritative period and appending audit evidence must
  be one durable transaction. The pure lifecycle value object is not a close
  authorization or audit mechanism.

## Deliberately not migrated

The existing `FinancialPeriodCloseRecord`, audit event, checklist readiness,
report-package evidence, close workflow and local snapshot repository remain
in `ky_accounting` for compatibility. They are workflow/persistence DTOs with
an existing snapshot schema; moving them without migrating every snapshot
consumer would create an unsafe storage/API boundary change.

The current local snapshot implementation is not a substitute for a
transactional, tenant-scoped period-control adapter. A future adapter must
commit period state, immutable close/reopen audit, closing-entry reference,
and outbox events atomically.

## Compatibility

Old CoA model and validator paths forward-export the neutral types. Existing
consumers retain their import paths while new adapters depend directly on
`alhambra_accounting`.
