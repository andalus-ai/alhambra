# Accounting Core Domain Contract (M2-B)

**Status:** Architecture contract and implementation gate. This document does not claim that durable ledger posting is already implemented.
**Scope:** `modules/finance/**`, accounting-facing host integrations and future accounting packages.
**Depends on:** Finance M0 inventory; M1/M1-B source and dependency audit; M2-A exact Money/Currency contract (PR #313 is the current review point).

## 1. Goal

Establish one canonical, Flutter-independent accounting domain that can be composed by an Accounting-only application or selected by POS, Commerce, Project, Construction and enterprise hosts. The accounting core owns accounting truth. It does not own the operational workflows that produce accounting source documents.

The first implementation target is a dependable double-entry general ledger. Subledgers, statutory/localization packs and UI contributions build on that foundation rather than introducing parallel journals or balance stores.

## 2. Canonical bounded contexts

| Context | Owns | Must not own |
|---|---|---|
| Accounting foundation | Accounting identity, exact Money/Currency integration, fiscal calendar, accounting policy profile | UI, database driver, payment provider |
| Chart of Accounts | Account code, name/translations, type, normal balance, parent, posting eligibility, effective dates, status | Inventory item/category |
| Journal management | Draft, review, approval, posting, reversal and adjustment lifecycle | Invoice/payment execution |
| General Ledger | Immutable posted journal lines and account activity | Operational stock/payment state |
| Period control | Fiscal year, periods, open/soft-close/hard-close/reopen controls and close evidence | Global application workspace lifecycle |
| Reporting | Trial balance, balance sheet, profit/loss, cash flow, general-ledger views and report mappings | Independent mutable balances |
| Accounting integration | Source references, posting policies, source adapters and reconciliation | Ownership of source module records |

AR/AP, Billing, Treasury, Tax, Fixed Assets, Inventory valuation and Budgeting remain separate capabilities where their lifecycle warrants it. They integrate through typed journal requests/events and explicit account mappings.

## 3. Core aggregates and value objects

### Company accounting profile
- Stable company/legal-entity ID and trusted tenant scope.
- Functional/base currency, fiscal-year convention, timezone and accounting policy profile.
- Effective-dated accounting settings and localization configuration.
- A branch is an organizational dimension, not automatically a separate legal entity or ledger.

### Account
- Stable account ID; company/ledger scope; unique code within its chart and effective period.
- Localized display name, account type, normal side, parent account and optional reporting classifications.
- Posting-enabled/control-account flags and lifecycle status.
- Prevent posting to inactive, header/group, out-of-scope or otherwise non-postable accounts.
- Changes to code, hierarchy and policy after use must preserve historical interpretation.

### Journal entry
- Stable journal ID and company/tenant scope.
- Journal number/series, accounting date, document date, source type and stable source reference.
- Description, currency policy, exchange-rate evidence when applicable, dimensions and attachments/evidence references.
- Immutable draft snapshot at command boundary; explicit status and revision.
- Lines contain account, debit/credit side, exact amount, optional transaction currency/functional amount, tax and dimensions.
- Require at least two effective lines; no zero/negative line values; no line may be both debit and credit.

### Posted ledger transaction
- Immutable posting ID linked to journal ID and source identity.
- Posting sequence, accounting period, actor/approver identity, timestamps and policy version.
- Persisted ledger lines are the source of truth. Balances are derived or maintained only as rebuildable, transactionally consistent projections.
- Reversal links to the original posting; the original is never edited or deleted.

### Accounting period
- Company-scoped fiscal year and period with explicit date boundaries and lifecycle.
- No posting into a closed period unless an authorized reopen/correction policy explicitly permits it.
- Period close captures required reconciliations, adjustment journals, sign-offs and immutable close evidence.

## 4. Journal and posting invariants

Posting is a domain command executed by a trusted host/application service, not a widget callback.

1. Resolve authenticated actor, tenant and company from trusted host context. Never trust scope copied from a client payload.
2. Validate journal ownership, source reference, command revision and posting permission.
3. Validate all accounts exist, belong to the selected chart/company, are active and accept postings.
4. Validate the accounting date maps to an open period and policy permits the journal type.
5. Validate amounts with the shared exact Money/Currency contract. No binary floating point or epsilon comparisons.
6. Balance debit and credit totals exactly per ledger currency/policy. Foreign-currency journals must retain transaction amounts, functional amounts, rate, rate source, rate date and rounding policy; never add unlike currencies.
7. Validate dimensions, tax treatment, control-account rules, approval requirements and segregation of duties.
8. Enforce source idempotency under a unique key scoped by tenant/company/source system/source type/source ID/event version (or an equally strong canonical identity).
9. Atomically persist journal state, posted ledger header/lines, idempotency record, durable audit record and outbox event in one transaction.
10. Return the already-posted result for an exact idempotent replay; reject conflicting reuse of the same source identity with different content.
11. Publish an outbox event after commit. Delivery is at-least-once; consumers deduplicate by immutable event ID.
12. Posted journals are immutable. Corrections use linked reversal and replacement/adjustment entries with full audit lineage.

Missing tenant/company, permission, period state, required approval, audit persistence or transaction support fails closed. In-memory stores are test/reference adapters only and must not be represented as durable production posting.

## 5. Accounting dimensions and multi-entity support

Support optional dimensions without hardcoding product-specific concepts into the ledger:
- Branch/location
- Department/cost centre
- Project/contract/work package
- Product/service category
- Customer/vendor/employee/party reference
- Fund, grant or business unit where policy requires it

Dimensions are typed references with company policy controlling allowed values and requiredness. They do not replace account IDs or authorization checks.

Multi-company support requires explicit ledger/legal-entity boundaries, intercompany due-to/due-from journals, elimination/consolidation mappings and currency translation policy. Do not merge company balances merely because companies share a tenant. Consolidation is a reporting process over scoped ledgers, not cross-company posting without authorization.

## 6. Reports are ledger projections

- General ledger: posted lines ordered by posting sequence/accounting date with opening and running balances.
- Trial balance: debit/credit totals by account and period; totals reconcile to posted ledger lines.
- Balance sheet: effective-dated account/report mapping and retained earnings treatment.
- Profit and loss: period activity with comparative periods and configurable classification.
- Cash flow: classified cash/bank movements with reconciliation to cash accounts.
- Statement/report packs: versioned mapping, policy and disclosure metadata.

Reports must be reproducible for a selected company, ledger, period, currency, dimensions and report-definition version. Drafts and unposted operational transactions are not silently included in statutory balances.

## 7. Localization and accounting policy

Keep generic accounting mechanics separate from jurisdiction-specific policy:
- Indonesia: configurable chart templates, fiscal/tax periods, local tax accounts and reporting mappings; local statutory/tax rules must be versioned and validated by qualified domain owners before claiming compliance.
- IFRS and other frameworks: policy profiles, report mappings and disclosure packs; do not bake one framework into Account or Journal core.
- Syirkah/sharia: explicit contracts and policy modules for profit allocation, restricted funds and prohibited transactions. Allocation policy produces auditable journal instructions; it does not mutate posted ledger history.
- Cash/accrual basis, inventory valuation, depreciation and revenue recognition are policy/adapter inputs with effective dates.

No claim of tax, IFRS, PSAK or sharia compliance is made solely by implementing these abstractions.

## 8. Package and dependency boundaries

Target logical packages (not a mandate to create one package per folder):

- `accounting_domain`: pure Dart value objects, aggregates, invariants and domain events.
- `accounting_application`: commands/queries and orchestration ports; depends on domain only.
- `accounting_reporting`: read models and report contracts over ledger query ports.
- `accounting_persistence_<adapter>`: optional host-selected durable database adapter implementing transaction, uniqueness and locking guarantees.
- `accounting_ui`: optional Flutter screens/providers; consumes application ports and DTOs.
- `accounting_localization_<jurisdiction>`: optional chart/report/tax mapping packs.
- `accounting_syirkah`: optional specialized policy pack over generic accounting contracts.

These are target boundaries. Final package count/names are gated on M1-B graph evidence, persisted-key inventory and real consumer analysis. Do not publish placeholder packages or duplicate Money/Currency types. Keep Alhambra plugin metadata/lifecycle integration outside the domain package and reuse existing plugin contracts only when a real UI contribution is ready.

## 9. Mapping current legacy families

| Existing family | Target disposition | Guardrail |
|---|---|---|
| `ky_accounting/accounting/accounting_core` | Strongest journal/CoA candidate; migrate behind canonical contracts | Replace double and in-memory assumptions before production posting |
| `accounting/gl` | Legacy GL UI/read-model candidate | Compare semantics, providers, persisted filters and consumers before forwarding/deprecation |
| `accounting/financial_statement` | Legacy statement presentation/read model | Rebuild from canonical ledger query contracts |
| `ky_financial_core` | Legacy broad Finance application surface | Extract bounded capabilities; do not treat broad UI as the accounting domain |
| `acc_core`, `acc_gl` | Generated Calculator placeholders | No canonical domain ownership; no deletion until references are traced |
| `financial_closing` | Period close/report workflow candidate | Separate Syirkah policy and standalone UI from generic close service |
| `inventory` | Inventory/Supply Chain ownership leakage | Preserve compatibility while migrating source ownership; Finance receives valuation events |

This mapping is provisional until the source dependency graph and consumer audit are reviewed.

## 10. Required test matrix

- Money: exact arithmetic, currency mismatch, precision, explicit rounding, serialization round trips and overflow boundaries.
- CoA: unique codes, hierarchy cycles, non-postable headers, inactive accounts, effective dates and company isolation.
- Journal: minimum lines, exact balancing, invalid side/amount, dimensions and tax requirements.
- Posting: authorization denial, missing scope, closed period, approval/SoD, source replay, conflicting replay, concurrent duplicate attempts and rollback at every persistence boundary.
- Ledger: immutability, deterministic ordering, reversal lineage and projection rebuild/reconciliation.
- Period close: close blockers, sign-off, reopen policy, post-close correction and repeatable close.
- Reports: trial-balance equality, period boundaries, dimensions, comparative periods and report-version reproducibility.
- Host integration: POS/Commerce/Project source adapters without making their packages depend on Accounting UI or persistence implementation.

## 11. Milestone gates

- **M2-A:** exact shared Money/Currency contract reviewed and merged. Current review: PR #313.
- **M2-B:** this accounting domain contract reviewed; M1-B graph artifact and persisted-data/consumer inventory accepted.
- **M2-C:** implement pure-Dart Account, AccountingPeriod, JournalDraft, JournalLine and posting validation using the shared money contract; tests first.
- **M3-A:** define durable transaction/idempotency/audit/outbox ports and adapter conformance tests.
- **M3-B:** implement one durable adapter and prove atomic posting, replay safety, concurrency and rollback; no production claim before this gate.
- **M3-C:** migrate GL/trial balance/statements/close read paths through canonical ledger queries with compatibility adapters.
- **M4:** extract AR/AP, Treasury, Tax, Fixed Assets and other sub-capabilities based on verified independent lifecycle and consumers.

## 12. Validation and limitations

This milestone is documentation-only. It does not move/delete source, change runtime behavior, claim package/plugin readiness or claim a Dart/Flutter test pass. The repository GitHub interface does not execute Dart/Flutter tests. CI and a checked-out workspace are required for formatter, analyzer, package tests and host integration tests.
