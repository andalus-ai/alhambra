# Finance Accounting Migration Readiness — M1e

**Status:** evidence and sequencing plan; no migration authorization  
**Scope:** legacy `ky_cashier`, `modules/finance/cash/`, `ky_accounting`, `ky_accounting_sqlite`, and `financial_closing`, compared with the canonical Finance capability packages.

## Purpose

Consolidate the M1a–M1d findings into a safe, dependency-ordered migration plan. This report is intentionally documentation-only. It does not declare any legacy package unused, authorize deletion, or imply that external consumers and deployed data have been exhaustively discovered.

## Evidence baseline

The preceding audits establish the following:

| Area | Evidence-backed classification | Existing canonical direction | Open proof required |
|---|---|---|---|
| `ky_cashier` | Small legacy POS/cashier source with a local SQLite ticket store and no repository import/export/part inbound edges found by the lexical graph | Commerce/POS owns register, cashier, checkout, ticket/order and receipt workflows; Finance Cash owns financial accounts and movements | External consumers, deployed database copies/backups, credential rotation, ticket export/import and operational ownership |
| `modules/finance/cash/` | Standalone in-memory demo/report prototype; no package manifest or durable persistence | `alhambra_finance_cash`, application and SQLite adapter already provide the canonical cash domain and persistence boundary | External embedding, any copied demo data, and whether any report UI has an independently maintained consumer |
| `ky_accounting` | Large transitional Accounting application with public compatibility exports and legacy host/storage contracts | `alhambra_accounting` is the Flutter-independent domain/contract boundary | Full host and downstream consumer closure, durable master-data unit-of-work, route/provider integration and persisted schema/key inventory |
| `ky_accounting_sqlite` | Combined adapter still has a dependency on `ky_accounting`; exact-money implementation already imports the canonical Accounting domain | Keep storage engine and host dependencies behind adapter boundaries; split only after compatibility tests | Exact legacy adapter surface, schema ownership, migrations, transaction boundaries, backup/restore and all external callers |
| `financial_closing` | Standalone report/form prototypes with floating-point calculations, sample data and unverified formulas | Period-close orchestration must be typed, authorized and backed by authoritative Finance/Accounting records | Business owner, close state machine, source-of-truth inputs, adjustment/reversal semantics, approvals and verified formulas |

The source graph is lexical evidence only. Absence of an in-repository import/export/part edge is not proof that dynamic loading, external packages, deployed binaries, scripts, or downstream repositories do not consume a package.

## Ownership rules

1. Commerce/POS owns operational checkout, registers, shifts, tickets, receipts and payment interaction. A POS ticket or payment callback is not an Accounting journal.
2. Finance Cash owns financial cash accounts, approved cash movements, counts, balances, variance and reconciliation. Generic income/expense categories are not interchangeable with cash movements.
3. Accounting owns journal, ledger, posting rules, period controls and accounting evidence. Billing owns invoice lifecycle; it does not own journal semantics.
4. Period closing is an Accounting/Finance workflow over authoritative, typed source records. A report screen or aggregate map is not a close process.
5. Shared Money remains a common exact-money value/contract; do not create another POS- or report-local money abstraction.
6. Domain, application orchestration, persistence adapters and Flutter/UI composition remain separate. Optional SQLite and host integrations must not leak into the domain.

## Required migration gates

No source move, package deletion, schema rewrite or dependency inversion should proceed until the relevant gates are evidenced.

### Gate A — consumer and deployment closure

- Enumerate public barrels, package imports, route registration, plugin/feature registries, provider overrides, generated references and dynamic loading.
- Search all repository roots and package manifests; record exact search scope and scanner limitations.
- Identify downstream repositories, published package consumers, deployed app versions, scripts and operational integrations with their owners.
- Record explicit unknowns. Never translate “no matches found” into “no consumers”.

### Gate B — data and compatibility inventory

- Inventory database filenames, table names, schema versions, key-value prefixes, serialized payloads, file exports/imports and backup/restore paths.
- Record tenant, legal entity, business unit, store, account and period scoping where present; flag missing scope rather than inventing it.
- Capture numeric representation, currency and scale provenance, timestamp/time-zone semantics, identifiers and idempotency behavior.
- Define read/write compatibility and rollback requirements before changing storage. Do not migrate floating-point samples or infer currency/rounding.

### Gate C — canonical contract completeness

- Verify domain invariants and application use cases independently of Flutter and storage engines.
- Close durable master-data transactional boundaries before routing legacy workflows to the new domain.
- Preserve exact-posting behavior, source identifiers, idempotency, audit evidence, reversals and concurrency guarantees.
- Keep actor, tenant and authorization context host-supplied and validated at the application boundary.

### Gate D — adapter separation

- First add contract-level tests around the current legacy SQLite adapter and its actual schema behavior.
- Extract the canonical adapter only when it can depend on `alhambra_accounting` and neutral persistence contracts without changing on-disk compatibility.
- Keep a compatibility facade only where verified callers require it; do not add guessed dependencies or placeholder APIs.
- Prove transaction atomicity, upgrade/downgrade policy, backup/restore and corruption/error behavior.

### Gate E — reporting and period-close correctness

- Define typed read models and source ownership for trial balance, ledger, cash movement and close status.
- Separate revenue, other income, expenditure, cash flow and non-cash journals according to verified accounting semantics.
- Specify period boundaries, timezone, opening balances, adjustments, reversals, lock/reopen permissions and audit trail.
- Validate formulas and report outputs against approved fixtures and accountable domain owners before production use.

### Gate F — staged rollout and retirement

- Introduce compatibility reads or dual-read verification only where safe and measurable; avoid uncontrolled dual writes.
- Reconcile row counts, balances, journal totals, identifiers and audit histories before cutover.
- Define observability, operator recovery, rollback and data retention.
- Retire legacy paths only after owner sign-off, consumer closure, production telemetry and backup/restore evidence.

## Recommended execution order

1. **M1f — Accounting storage contract inventory:** document exact schemas, keys, serialized forms, migration history and transaction behavior for `ky_accounting` and `ky_accounting_sqlite`. No schema changes.
2. **M1g — canonical Accounting contract gap closure:** specify and test missing durable master-data unit-of-work and transaction semantics in the canonical domain/application packages. Implement only after tests establish the contract.
3. **M1h — SQLite adapter decoupling design:** define the compatibility boundary and tests required to remove the Flutter/application dependency while preserving the existing on-disk format. Do not split prematurely.
4. **M1i — host/consumer integration plan:** obtain explicit downstream/deployment ownership and identify a supported host composition path; keep the current workbench's non-composition fact distinct from external use.
5. **M1j — reporting and close domain design:** define typed period-close workflow and verified reporting semantics with business-owner evidence; do not port the `financial_closing` prototype as-is.
6. **Separate migration PRs:** only after gates A–F pass for a bounded area. Cashier/POS and Finance Cash migrations remain separate from Accounting migration.

## PR and validation discipline

- Keep audit, contract design, implementation, data migration and retirement in separate reviewable changes.
- Every implementation PR must include targeted tests, compatibility evidence and a rollback statement.
- Do not refresh architecture baselines merely to silence newly discovered debt.
- Report CI status from the exact PR head SHA; queued or missing checks are not passes.
- If a source or deployed-data owner cannot be identified, preserve the legacy path and record the unresolved ownership.

## Decision

Proceed with M1f as a read-only storage/schema inventory. The existing evidence supports a staged migration plan, not a bulk consolidation. Preserve all legacy source and data until the relevant gates are satisfied.
