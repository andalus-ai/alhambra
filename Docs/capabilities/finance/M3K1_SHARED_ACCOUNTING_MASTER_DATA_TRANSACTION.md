# M3-K1 — Shared Accounting master-data transaction port

## Decision

Define one additive transaction capability that composes the existing exact-ledger posting contract with the existing chart-of-accounts and financial-period domain models. Do not add a second CoA or period model, repository family, database schema, or snapshot authority.

The new public contracts are:

- `AccountingPersistenceScope`: trusted tenant, legal-entity and accounting-company identity.
- `AccountingMasterDataTransaction`: transaction-bound CoA and financial-period reads/writes plus the existing exact-posting context and ledger operations.
- `AccountingPersistenceUnitOfWork`: a host adapter entry point for the combined transaction, while retaining the exact-posting entry point for source compatibility.

## Scope mapping

The host must supply all three identifiers. `legalEntityId` and `companyId` are deliberately distinct: the host owns and tests their mapping. No adapter may infer one from the other, from `AccountingAccount.entityId`, branch metadata, UI selection or snapshot contents.

Every operation on one transaction is implicitly scoped to its immutable trusted scope. SQL implementations must use composite tenant/company constraints and must not permit callers to override scope through method arguments.

## Transaction invariants

A production adapter implementing this port must demonstrate:

1. CoA reads and writes, period reads and writes, exact posting, idempotency, audit and outbox use one physical database connection and transaction.
2. Existing CoA setup/edit commands write the same records read by posting validation.
3. Period close/reopen commands write the same records read by posting validation.
4. Account identity/code uniqueness and period identity/range constraints are tenant/company scoped.
5. Posting and account/period mutations serialize deterministically; a period close that wins the serialization order prevents a later posting into that closed period.
6. All participating writes roll back together on any failure.
7. Transaction handles are invalid after callback completion; nested and overlapping calls fail before SQL is issued.
8. Authorization is performed by the application boundary before reads or writes; this port does not confer authorization.
9. SQLite remains an optional embedded/single-host adapter. Multi-instance deployments require a server-grade transactional adapter with equivalent semantics.

## Verified integration boundary

The current `ky_accounting` source has no durable CoA repository. `chartOfAccountsProvider` is initialized from the hard-coded sample `accountsProvider` and maps the legacy four-field account into richer defaults (including IDR currency and inferred reporting/tax classifications). It is demo/bootstrap state, not canonical master data.

Financial periods currently use `FinanceSnapshotStorage` and the logical snapshot key `accounting.financial_period_close.snapshot.v1`. That store exposes only asynchronous snapshot read/write and is not a database transaction/session API. Period repository mutations currently schedule persistence asynchronously.

The exact SQLite adapter owns exact ledger, idempotency, audit and outbox tables. Its transaction does not implement the new combined master-data capability. The current host's Kaysir local-storage integration is not present in this repository boundary; the `ky_accounting` README already records unresolved legacy Kaysir imports and host migration responsibility.

The placeholder `acc_core` and `acc_gl` packages are not substitutes: their READMEs explicitly state they are generated starter packages, not implementations.

## Explicit non-goals

- No new CoA or period tables in the exact-ledger SQLite adapter.
- No copying the demo account list into persistence.
- No dual-write between snapshot storage and a new database.
- No automatic conversion of `legalEntityId` to `companyId`.
- No change to the existing M3-G fail-closed validator.
- No production-readiness claim from interface tests or in-memory fakes.

## Acceptance tests for a concrete adapter

- Scope isolation across tenant and company for account, period, posting, idempotency, audit and outbox.
- Existing account edits are visible to posting without a second write path.
- Inactive/non-postable account and currency mismatch rejection.
- Duplicate account ID/code rejection within scope and allowance across isolated scopes.
- Period boundary, missing, overlapping and ambiguous period behavior.
- Concurrent account deactivation versus posting.
- Concurrent period close/reopen versus posting, with deterministic serialization.
- Rollback across master data, ledger, idempotency, audit and outbox.
- Restart recovery and legacy snapshot import/rollback fixtures.
- Nested/overlapping transaction rejection and escaped-handle invalidation.

## Outcome

M3-K1 establishes the missing shared-session API without pretending that the absent host storage implementation has been integrated. The next gate is to locate or restore the real host-owned Kaysir persistence adapter and wire its existing CoA and period write paths to this contract. Until that work and the adapter conformance suite pass, production exact posting remains fail-closed.


## M3-K6 neutral contract consolidation

The canonical Flutter-independent transaction is now exported by
`alhambra_accounting` as `AccountingMasterDataTransaction` and
`AccountingMasterDataUnitOfWork`. The transaction composes exact posting with
scoped CoA/financial-period operations, optimistic revisions, immutable period
audit and a transactional outbox. Its exact-only and combined unit-of-work
entry points must share the same physical transaction engine.

The M3-K1 types remain in `ky_accounting` temporarily because their public
surface uses transitional workflow DTOs. They are compatibility integration
ports, not permission to create another database, repository family or source
of financial truth. New adapters should implement the neutral contract and
map legacy workflow records at the application boundary.
