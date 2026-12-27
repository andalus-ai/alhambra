# M3-K4 — Exact posting contract extraction

## Outcome

The neutral `alhambra_accounting` package now owns exact-money journal and ledger models, posting identity/idempotency/audit/outbox records, and the exact posting transaction/unit-of-work interfaces.

The package depends on `ky_money` and `crypto`; it remains Flutter- and database-independent. SHA-256 canonical payload fingerprinting moved with the exact ledger model.

## Compatibility and adapter impact

- Existing `ky_accounting` model/port paths forward-export the neutral types.
- Legacy double-based journal APIs remain in the transitional package and are not part of the exact workflow.
- Exact SQLite posting now implements the neutral exact transaction interface directly rather than inheriting the legacy double-based posting transaction.
- The SQLite adapter has a direct dependency on `alhambra_accounting`; its existing table family, schema version and serialized payload shape are unchanged.

## Invariants preserved

- Positive exact Money line amounts and a single currency per journal/posting.
- Exact debit/credit balancing without floating-point tolerance.
- Version-1 JSON payload fields and enum names remain unchanged.
- Canonical fingerprint excludes generated posting ID and posted timestamp, while preserving line order.
- Source identity retains tenant, company, source system, source type, source ID and event version.
- Exact transaction API retains atomic ledger, idempotency, audit and outbox operations.

## Explicit non-goals

This milestone does not move Account/CoA or Financial Period domain models, the authoritative posting-context validator, application coordinator, legacy journal APIs, or SQLite schema ownership. It does not implement a server adapter or claim production readiness.

## Validation status

Pure Dart tests were added for exact arithmetic, JSON round-trip, stable fingerprint and source identity equality. The local execution environment does not provide Dart/Flutter; formatter, analyzer and tests have not been run here. CI and SQLite integration tests must confirm the compatibility boundary and transaction behavior.

## Next gate

M3-K5 should extract the authoritative Accounting account and financial-period contracts without dragging UI models, Riverpod or snapshot persistence into the neutral package. Then wire the neutral `AccountingPersistenceUnitOfWork` to the SQLite adapter only after the CoA/period schema and tenant/company mapping are explicitly audited.
