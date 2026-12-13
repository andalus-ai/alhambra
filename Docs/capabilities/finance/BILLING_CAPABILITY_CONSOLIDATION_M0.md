# Billing Capability Consolidation — M0 Baseline

**Status:** Architecture and source-inventory baseline. No legacy billing source has been moved, deleted, or behaviorally changed.
**Owner:** Finance capability.
**Scope:** `modules/finance/billing/**`, `modules/finance/ky_billing/**`, and their consumers.

## Objective

Establish one reusable Billing capability for products that need invoicing and receivable lifecycle management without requiring a full Finance application. Billing must compose independently and integrate with Accounting, AR, Payment, Tax, Commerce, Project and host services through explicit contracts.

This is an ownership and safety milestone, not a claim that the current `billing/` or `ky_billing/` trees are production-ready packages.

## Confirmed repository evidence

The existing Finance inventory records:

- `billing/` is a legacy billing UI/source area with a minimal status artifact.
- `ky_billing/` is a nested package candidate whose public entry point is a Calculator placeholder, not a usable billing SDK.
- Billing overlaps Accounts Receivable/Payable and payment-related source in `ky_financial_core/`.
- The existing finance tree has incomplete public barrels, package metadata and consumer/persistence tracing. No source retirement is authorized by the available evidence.

The initial M0 inventory is documented in [Finance module consolidation M0](../../FINANCE_MODULE_CONSOLIDATION_M0.md). This document narrows the next audit to Billing and records the target boundaries; it does not substitute for a checkout-backed file/import/route/provider/persistence graph.

## Canonical ownership

| Concern | Owner | Billing integration |
|---|---|---|
| Invoice, credit note, debit note, billing schedule and billing document lifecycle | Billing | Canonical document state and lifecycle |
| Customer identity, legal entity and billing address | Customer/Identity or host | Consume stable scoped party references and snapshots |
| Product/service identity and order/contract source | Commerce, Project or source capability | Consume immutable source-document references |
| Pricing, discounts and price calculation | Pricing/Commerce or source capability | Consume an approved priced snapshot; do not recalculate silently |
| Tax determination | Tax capability / jurisdiction adapter | Consume versioned tax decisions and retain applied tax breakdown |
| Receivable balance, allocation and write-off accounting | Accounts Receivable / Finance | Billing emits source facts/commands; AR owns receivable subledger |
| General ledger and journal posting | Accounting | Consume approved posting intents through the durable posting coordinator |
| Payment execution and provider callbacks | Payment capability / host adapter | Consume payment allocation/settlement facts; never treat callback as ledger posting |
| Dunning, reminders and delivery | Messaging / host adapter | Consume lifecycle events and delivery policy |
| PDF, email, e-invoice and external submission | Document / host adapters | Render or submit versioned invoice snapshots; external acceptance is distinct from issue |
| Tenant, legal entity, authorization, persistence and transaction boundary | Application host + Finance adapters | Supply trusted scope and durable ports |

Do not create a second Money/Currency implementation, customer master, order model, payment processor, receivable ledger or general ledger inside Billing.

## Target capability model

The target model is intentionally additive and source-neutral:

- **Billing account/reference:** stable link to a customer or legal party, scoped to tenant and legal entity. Billing does not own party identity.
- **Billable source:** immutable reference to an approved order, subscription period, project milestone, usage statement or manually approved charge.
- **Invoice draft:** editable composition of lines, quantities, exact monetary values, currency, tax evidence, billing/due dates, terms and source references.
- **Issued invoice:** immutable, versioned snapshot with stable number, issue timestamp, legal entity/issuer and recipient snapshots, line/tax/total breakdown and document hash/provenance where supported.
- **Credit/debit note:** separate corrective documents linked to the original issued invoice; never rewrite an issued invoice to correct history.
- **Billing schedule:** optional recurrence/instalment intent. A schedule creates billable work; it does not itself prove invoice issuance or payment.
- **Settlement allocation:** reference to an AR-owned allocation of received funds against one or more invoices. Payment provider state and accounting posting remain separate.
- **Lifecycle event:** stable event ID, tenant/legal-entity scope, aggregate ID/revision, event type and occurred-at timestamp. Consumers deduplicate by event ID.

Subscription, usage metering, tax calculation, e-invoice network connectivity, dunning policy and payment execution are optional integrations or later sub-capabilities. They must not be made mandatory dependencies of a basic invoice capability.

## Invariants and failure behavior

1. **Exact money:** authoritative amounts use the canonical Finance Money/Currency contract with explicit currency, scale and rounding policy. Never use binary floating point for totals, tax or balances.
2. **Snapshot integrity:** once issued, invoice content and numbering are immutable. Corrections use credit/debit notes or an explicitly governed cancellation path.
3. **Numbering:** number allocation is scoped by tenant/legal entity and configured series/period. Concurrent issuance must be protected by a durable uniqueness/transaction boundary; client-generated numbers are not authoritative.
4. **Idempotency:** issuance, source ingestion, schedule materialization and external submission use stable idempotency keys. A retry of an ambiguous operation must reconcile authoritative state before repeating side effects.
5. **Scope and authorization:** tenant and legal-entity scope comes from trusted host context. Missing scope, authorization, required approval or audit persistence fails closed.
6. **Tax evidence:** preserve applied rates, jurisdiction, taxable basis, exemption/reverse-charge reason and policy/version references needed to explain the issued total. Do not infer tax from locale or currency.
7. **Dates:** issue date, due date, service period, tax point and timezone are distinct fields. Do not derive legal dates from the device locale.
8. **Lifecycle:** draft, approval, issue, delivery, partial settlement, paid, overdue, disputed, void/cancelled and credited states must have explicit allowed transitions. Delivery failure does not undo issuance; payment callback does not mark an invoice paid until an authoritative allocation is committed.
9. **Atomicity:** invoice issue, number reservation, source idempotency, immutable audit and required outbox event must share a documented durable transaction boundary. If the adapter cannot provide it, report the weaker guarantee explicitly.
10. **Events:** outbox delivery is at-least-once unless an end-to-end protocol proves otherwise. Consumers deduplicate stable event IDs; stale aggregate revisions must not overwrite newer state.
11. **Privacy:** avoid storing payment credentials or unnecessary personal data on invoices. Logs and events must not expose secrets or full sensitive payment payloads.
12. **Offline/mobile:** local drafts may be useful, but an offline client cannot authoritatively allocate legal invoice numbers, issue documents or settle receivables without a host-authorized durable commit.

## Composition profiles

- **Invoice-only host:** Billing document lifecycle plus host-supplied party, pricing/tax evidence, document rendering and durable store ports. No full GL UI required.
- **Commerce/POS host:** consume finalized order/checkout facts; payment and cash-session flows remain owned by their capabilities; Billing creates receivable documents only when the business policy requires them.
- **Project host:** consume approved milestone/progress/contract billables; Project remains owner of operational project state.
- **Subscription/usage host:** schedule or metering adapter produces billable source records; Billing owns invoice composition and issue.
- **Finance host:** integrate issued invoices with AR, tax reporting and Accounting posting through canonical Finance contracts.

A host may use Billing domain/application ports without adopting Billing's optional screens or navigation contribution.

## Audit required before source changes

The next source-backed milestone must:

1. Enumerate every tracked file under both legacy trees and inspect all nested manifests, barrels, generated files and tests.
2. Trace repository-wide imports/exports/parts, routes/deep links, providers, DI registrations and host composition.
3. Trace serialization, LocalDB/Hive/preferences/SQL keys, schema versions, backup/export/import paths and historical fixtures.
4. Identify the actual current invoice, billing-cycle, payment, tax, AR/AP and document models; distinguish real behavior from placeholder/demo UI.
5. Build a per-file disposition matrix: keep, canonicalize, migrate, compatibility-forward, deprecate, or retire—with evidence and consumer list.
6. Verify the canonical Finance Money/Currency and Accounting/AR contracts before adding any billing-specific monetary or posting API.
7. Record package readiness, public API, direct dependencies, supported SDK constraints and test gaps.

No file move, model replacement, persistence migration or deletion is approved by this baseline alone.

## Staged implementation

- **M0 — Ownership and target contract:** this document and documentation navigation.
- **M1 — Source/consumer/persistence audit:** evidence-backed inventory and compatibility matrix; no destructive migration.
- **M2 — Billing domain contract:** exact-money invoice values, immutable issued snapshots, notes, lifecycle transition policy and public API, reusing canonical Finance primitives.
- **M3 — Durable issuance:** host-injected transactional store, legal numbering, idempotency, audit and outbox with concurrency/replay/failure-injection tests.
- **M4 — AR/Tax/Payment integration:** explicit receivable allocation, tax evidence and payment settlement adapters; no duplicate ledger.
- **M5 — Host/plugin composition:** optional UI contribution, independent capability selection, mobile-first responsive screens, desktop/web adaptation and package release/CI only after package boundaries are verified.

## M0 validation and limitations

- Inspected repository root and module guidance, Finance module README/AGENTS, Finance capability landing page and Finance M0 inventory.
- Confirmed the documented legacy ownership conflict between `billing/`, placeholder `ky_billing/`, AR/AP and payment source.
- No billing implementation source was changed in this milestone.
- Full recursive source and consumer graph was not available from the inspected documentation; M1 must obtain checkout-backed evidence before implementation or retirement decisions.
- Formatter, analyzer, tests and CI were not run: documentation-only baseline.
