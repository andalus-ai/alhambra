# M3-H — CoA and financial-period persistence integration audit

**Status:** Source-reviewed integration decision; no second persistence authority introduced.  
**Scope:** Existing chart-of-accounts and financial-period state, snapshot ownership, and the M3-G exact-posting context capability.  
**Safety:** No historical snapshot keys, payloads, repositories, or domain models are rewritten in this milestone.

## Decision

Do not add new CoA or financial-period tables to `ky_accounting_sqlite` yet. The repository does not currently expose a single authoritative, tenant/company-scoped CoA and period repository that can be safely attached to the exact-ledger transaction.

Creating tables inside the exact-ledger adapter now would create a second source of truth: the current CoA provider is seeded from legacy in-memory demo data, while financial periods are held in a separate host-injected snapshot repository. A new SQLite copy would not automatically become the data read or written by those existing providers. It would therefore make the validator appear operational without proving that account edits and period close operations participate in the same transaction.

M3-H records the actual ownership and integration blockers. A later implementation must connect the existing write paths to a shared database session before enabling exact posting.

## 1. Chart of Accounts — verified current source

The current UI provider is `chartOfAccountsProvider` in `accounting/states/chart_of_accounts_provider.dart`. It constructs a `ChartOfAccountsNotifier` from `accountsProvider` in `states/adjusment/adjustment_provider.dart`.

The latter returns a hard-coded sample list and explicitly comments that a real app would load from a repository or API. There is no CoA persistence repository/provider in the inspected `ky_accounting` source tree.

The legacy `Account` model stores only `id`, `name`, `code` and `type`. Its adapter and the provider mapping create `AccountingAccount` values and infer defaults (including IDR currency and report/tax classifications). The richer `AccountingAccount` also carries hierarchy, active/postable flags, reporting section, cash-flow category, tax tag, currency, entity and branch metadata. Persisting the four-field legacy model as if it were the authoritative richer model would lose information.

**Conclusion:** the current provider is demo/bootstrap state, not an authoritative CoA repository. M3-H must not persist this sample list into a new ledger-owned table or infer company ownership from `entityId` / `branchId`.

## 2. Financial periods — verified current source

The period-close repository provider uses the host-injected `FinanceSnapshotStorage` contract and the established logical key:

`accounting.financial_period_close.snapshot.v1`

The host storage contract exposes a trusted `FinanceSnapshotScope` containing tenant and legal-entity IDs. However, the repository itself uses `periodKey` as its map key; the `FinancialPeriodCloseRecord` model has no tenant/company fields. Scope is therefore a property of the injected snapshot store, not of individual period records.

`LocalFinancialPeriodCloseRepository` stores the period records and close-audit events in one JSON snapshot (snapshot schemaVersion 1). Its `upsertRecord`, `appendAuditEvent` and `clear` methods schedule persistence with `unawaited`; the interface is synchronous and exposes no durable commit receipt. The snapshot store contract has only `read` and `write`, not a transaction/session API.

The period state notifier starts hydration asynchronously and its close/reopen methods update the repository synchronously. They do not await a durable commit before returning the updated record. This is acceptable only as current application-state behavior; it is not a transaction boundary for posting.

The snapshot reader also needs a separate hardening pass before it can be treated as a migration/import boundary: it does not enforce the top-level schemaVersion and silently skips malformed record/event entries that cannot be converted to JSON maps. The period model's legacy decoder defaults unknown status strings to open and missing reportGeneratedAt to the current time. Those compatibility defaults must not be reused for authoritative posting context or historical migration.

**Conclusion:** period close state is host-scoped snapshot state, not transactionally coordinated with exact ledger writes. The current snapshot contract cannot prevent a period from closing between an external read and posting.

## 3. Exact-ledger SQLite adapter — verified current boundary

`SqliteExactAccountingPostingUnitOfWork` owns exact posting, idempotency, audit and outbox tables. It uses `BEGIN IMMEDIATE` and can share an externally opened `sqlite3.Database` through `fromDatabase`, but its transaction object currently implements only `ExactAccountingPostingTransaction`.

It does not own CoA or financial-period records, nor does it share a transaction with the host's `FinanceSnapshotStorage` implementation. The host implementation and its physical database mapping are not present in this repository.

The M3-G validator correctly fails closed when the transaction lacks `ExactPostingContextTransaction`. Do not remove that guard or add a cache/snapshot fallback.

## 4. Integration requirements before a SQLite context adapter

A future adapter may implement `ExactPostingContextTransaction` only after all of the following are true:

1. **One canonical writer:** the CoA setup/edit path and period close/reopen path write to the same canonical records read by posting. No parallel copy or seed-only table.
2. **One physical session:** account/period reads, account/period mutations, posting, idempotency, audit and outbox use the same SQLite connection and transaction boundary.
3. **Trusted scope:** every record and query is scoped by authenticated tenant plus legal entity/company. The mapping between legalEntityId and the M3-G companyId must be explicit and tested; do not assume they are interchangeable.
4. **Stable identity:** CoA uniqueness is defined for account ID and account code within the correct company scope. Period identity and date-range uniqueness are defined within that same scope.
5. **Close/post serialization:** period close/reopen and posting contend on a database-enforced serialization/locking strategy. A posting cannot commit using a period state that was concurrently closed.
6. **Compatibility:** preserve the existing logical snapshot key and schemaVersion 1 reader as a legacy import path until host data, consumers, backups and rollback have been inspected. No automatic destructive migration or permanent dual-write.
7. **Durability:** account/period mutations return only after commit; failures are observable and never converted to empty state.
8. **Backend profile:** SQLite remains an embedded/single-host option. Multi-instance deployments require a server-grade transactional adapter with equivalent constraints.

## 5. Required conformance tests

- Existing CoA edits are visible to the exact posting validator without a second write path.
- An account from another tenant/company is never returned.
- Inactive and non-postable accounts are rejected; currency mismatch is rejected.
- Account disablement racing a posting is serialized and has deterministic outcomes.
- Period open/reopened/closed states and inclusive date boundaries are tested against the canonical period repository.
- Missing and overlapping/ambiguous periods fail closed.
- Period close racing a posting cannot allow a posting to commit after the close wins serialization.
- Rollback covers CoA/period mutations, posting, idempotency, audit and outbox when they are part of the same command.
- Restart recovery preserves account, period, audit and exact ledger state.
- Legacy snapshot fixtures prove round-trip compatibility; malformed and unsupported records are quarantined rather than silently dropped or defaulted.
- Tenant/legal-entity isolation is verified at both repository and SQL constraint levels.

## 6. CI evidence from M3-G

The merged M3-G PR (#616) had two failed checks:

- Finance package validation stopped at `dart format --output=none --set-exit-if-changed lib test`; the job reported 308 changed Dart files in the package formatting check. Analyze and package tests were skipped.
- Finance dependency audit failed an existing scanner unit test because its expected import list order differed from actual output. The test was `test_preserves_comment_markers_inside_uri_strings_and_ignores_comment_tail` in `scripts/architecture/test_source_dependency_graph.py`. Graph generation and downstream audit steps were skipped.

These failures are not evidence that M3-G code passed or failed its behavioral tests; those steps did not run. They must be repaired and the complete workflows rerun before production readiness is reconsidered.

## 7. M3-H outcome and next gate

**Completed:** audited the current CoA and period source paths; identified that neither is currently transaction-bound to the exact SQLite ledger adapter; documented schema/decoder and asynchronous persistence hazards; retained M3-G fail-closed behavior.

**Not implemented deliberately:** no duplicate CoA/period tables, no snapshot migration, no dual-write, no guessed company mapping, and no production enablement.

**Next implementation gate:** introduce a host-composed shared persistence session that is used by the existing CoA and period write paths as well as exact posting. This requires the real host `FinanceSnapshotStorage` implementation and its database/session wiring to be available in the repository. Once that canonical writer is identified, the SQLite adapter can implement the M3-G context capability against the same transaction instead of inventing a competing source of truth.
