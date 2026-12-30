# ky_billing

**Status: substantial legacy Billing implementation inside an unready package shell.**

The package root (`lib/ky_billing.dart`) still exposes only a generated Calculator placeholder, and its manifest/test are not production package metadata or Billing coverage. However, `lib/billing/` contains a substantial legacy implementation: invoice models and issue commands, line/tax/payment-schedule models, repositories, an issue outbox abstraction, Riverpod providers, route registry, utilities and UI.

Do not discard or rewrite this implementation wholesale. It is a migration source to audit and selectively canonicalize. It is also not yet a stable, installable Billing SDK: the public root barrel, dependencies, money contract, durable adapters, tenant/legal-entity enforcement, compatibility and tests need remediation.

Billing owns invoice documents and lifecycle. AR owns receivable balances/allocations; Accounting owns GL posting; Payment owns provider execution/settlement evidence; Tax owns jurisdictional decisions; Customer owns party identity. Commerce and Project provide billable source documents. Reuse canonical Finance contracts rather than adding duplicate Money/Currency or ledgers.

The default create/outbox providers currently use demo/in-memory adapters. They are not evidence of durable invoice issuance or production persistence.

## Status decoding safety

Use `parseBillingInvoiceStatusStrict` at persistence and integration boundaries. It throws a `FormatException` for an unknown value so callers can surface or quarantine incompatible records. Use `tryParseBillingInvoiceStatus` when the caller needs an explicit nullable result.

The deprecated `parseBillingInvoiceStatus` retains the historical unknown-to-`pending` fallback solely for compatibility. Do not use it for new persistence readers, API payloads or authoritative invoice decisions.

See [Billing M1 source and consumer audit](../../../Docs/capabilities/finance/BILLING_SOURCE_AND_CONSUMER_AUDIT_M1.md), [Billing M0 target contract](../../../Docs/capabilities/finance/BILLING_CAPABILITY_CONSOLIDATION_M0.md), [Finance module family](../README.md) and [Finance capability](../../../Docs/capabilities/finance/README.md).

## Exact-money migration boundary

New Billing domain code should use the Flutter-independent `ky_billing_domain` package and shared `ky_money` value type. Its versioned `BillingInvoiceMoneyTotals` contract is additive and validates currency consistency and total reconciliation.

Do not convert the legacy `double` fields or numeric issue payloads in place. The exact-money contract is not yet connected to the legacy UI, issue command, outbox or persistence. A migration still requires explicit source decimal data, currency assignment, rounding policy, versioned import/export and backup/restore fixtures.

## Host/plugin integration boundary

The legacy `BillingFeatures` / `FeatureRoutes` implementation still imports `ky_core` feature-route APIs, while the route contract audit imports the legacy `kaysir` feature-route API. Do not add guessed package versions or create another route/plugin manager.

The intended host integration is through Alhambra's existing `AlhambraPlugin`, `PluginContext.ui.views` and `PluginContext.ui.navigation` contracts. Keep deep-link/GoRouter compatibility separate from host navigation contributions; a navigation entry is not itself a deep-link route. The root public barrel remains intentionally unexpanded until the package dependencies and stable public API are reviewed.

See [Billing M2-D host/plugin integration audit](../../../Docs/capabilities/finance/BILLING_HOST_PLUGIN_INTEGRATION_AUDIT_M2D.md) for ownership, migration gates and known limitations.

## M2-D4 read adapter source gate

The current `BillingInvoice` model contains `tenantId` but no legal-entity identity, currency or exact-money totals. The supplied create repository is demo-only, and the issue outbox implementation is process-local memory with a tenant-only filter. Neither is a production invoice read source.

Do not implement `BillingInvoiceReader` by wrapping these legacy repositories, and do not infer legal entity or exact Money from legacy DTOs. The separate Accounting SQLite adapter is not a Billing invoice store. Keep the host reader and plugin integration deferred until a durable, authorized, tenant-and-legal-entity-scoped Billing source with exact monetary provenance is identified.

See [Billing M2-D4 host reader source audit](../../../Docs/capabilities/finance/BILLING_HOST_READER_SOURCE_AUDIT_M2D4.md) for source evidence and the next acceptance gate.

## M2-E1 persistence architecture decision

Billing persistence is an optional Finance adapter over the host-injected `alhambra_data.Database` / `DatabaseTransaction` contracts. The host owns database lifecycle, authenticated scope, authorization, encryption and backup/restore. Do not use generic preferences or LocalStore for authoritative invoice documents, and do not repurpose the Accounting SQLite posting adapter.

Billing owns drafts, immutable issued invoice snapshots, numbering, issue idempotency, audit and its transactional outbox. Every authoritative row and query is scoped by both tenant and legal entity. Issue snapshot, number reservation, idempotency, audit and outbox commit atomically. Exact Money is stored through the versioned `ky_billing_domain` contract; legacy doubles are not migrated implicitly. SQLite is optional for embedded/single-host use; multi-host deployments require a separate server-grade adapter.

See [Billing persistence architecture M2-E1](../../../Docs/capabilities/finance/BILLING_PERSISTENCE_ARCHITECTURE_M2E1.md).

## M2-E2 SQLite schema

The optional `ky_billing_sqlite` package adds Billing-owned schema v1 and a migration runner over the host-injected `alhambra_data.Database`. It keeps drafts separate from immutable invoice snapshots and defines scoped invoice, numbering-counter, idempotency, audit and outbox tables with tenant plus legal entity constraints.

This is a schema milestone only. No invoice reader, issuance coordinator, number reservation, replay/conflict handler, audit/outbox writer or authorization implementation is enabled. See [`ky_billing_sqlite`](../ky_billing_sqlite/README.md) and the [Billing persistence architecture](../../../Docs/capabilities/finance/BILLING_PERSISTENCE_ARCHITECTURE_M2E1.md).

## M15 shared empty-state presentation

The legacy `BillingEmptyState` and `BillingInvoiceEmptyState` widgets now compose the canonical `AHSectionSurface` and `AHIconBadge` primitives from `alhambra_ui`. Their Billing-owned messages, optional title/action, spacing, alignment and widget names remain in the existing compatibility locations.

Default surface, icon and text colors now follow the active theme. The `BillingEmptyState` color constructor parameters are nullable theme overrides; existing callers that pass explicit `Color` values remain valid. Callers that read those public fields should account for their nullable types.

The package manifest declares the direct `alhambra_ui` path dependency needed by these widget entry points. This does **not** make the broad legacy `billing.dart` barrel or the whole `ky_billing` package a production SDK: its unrelated Riverpod/route/application dependencies, root public API, legacy money conversion, durable host adapters and runtime consumers remain separate migration gates.

Focused widget tests cover primitive composition, caller actions, custom color overrides, default/custom invoice copy, dark theme and increased text scaling. See [F&B design-system extraction M15](../../../Docs/capabilities/fnb/FNB_DESIGN_SYSTEM_EXTRACTION_M15.md).

## M16 source and ownership audit

The legacy `ky_billing` tree is a mixed migration surface, not one bounded capability. The M16 audit records the current source evidence and separates invoice lifecycle from Commerce/POS catalogue and checkout, product/release management, diagnostics, cross-domain policy/relief, reporting and host navigation.

No source files or public APIs were moved or deleted. The complete consumer graph is still a required gate before extraction. See [Billing M16 source and consumer ownership audit](../../../Docs/capabilities/finance/BILLING_SOURCE_AND_CONSUMER_AUDIT_M16.md).


## M17 Commerce catalogue/cart/checkout ownership audit

The legacy Billing product catalogue, tenant cart and checkout are demo-only flows, not canonical Commerce Product/Cart/Checkout implementations. Commerce already owns product catalogue routes, operational cart, sales-channel checkout, payment selection, fulfillment and order creation. Billing checkout instead converts local cart rows into invoice line items and returns an in-memory receipt; it must not be replaced by Commerce checkout or treated as an order.

No source files or routes were moved. A complete checkout-backed consumer and persisted-data scan is still required before retiring the legacy Billing screens. See [Billing M17 Commerce source and consumer audit](../../../Docs/capabilities/finance/BILLING_COMMERCE_SOURCE_AND_CONSUMER_AUDIT_M17.md).


## M18 versioned billable-source boundary

The Flutter-independent `ky_billing_domain` package now defines
`BillingBillableSourceSnapshot`, reusing shared exact Money, invoice line,
party and tax evidence values. The application package defines an
exact-revision `BillingBillableSourceReader` port that receives trusted
tenant/legal-entity/actor scope from the host and must authorize and constrain
every source read. This is a contract milestone only: no Commerce adapter,
invoice-draft coordinator, fingerprint canonicalizer or legacy double
conversion is enabled. See [Billing M18 billable-source contract](../../../Docs/capabilities/finance/BILLING_BILLABLE_SOURCE_CONTRACT_M18.md).


## M19 invoice draft coordinator

The Flutter-independent application layer now has an authorized
`BillingInvoiceDraftCoordinator` that resolves the exact M18 billable source,
checks source identity and tenant/legal-entity scope, requires a host-injected
canonical fingerprint verifier, and creates a versioned Billing draft snapshot.
The optional SQLite adapter reuses the existing schema-v2 `billing_drafts`
table and provides atomic create-or-replay behavior under tenant and legal
entity scope. Identical retries replay; changed content conflicts.

This does not connect the legacy `double`-based Flutter draft composer, issue
an invoice, reserve a legal invoice number, calculate tax/pricing, or create
AR/GL/payment effects. Draft editing and issue conversion remain separate
lifecycle work. See [Billing M19 invoice draft coordinator](../../../Docs/capabilities/finance/BILLING_INVOICE_DRAFT_COORDINATOR_M19.md).


## M20 invoice draft revision control

The SQLite draft store now supports scoped compare-and-swap revisions and stores complete immutable revision snapshots in schema v3. Existing schema-v2 drafts are backfilled as revision 1. Draft edits preserve the original billable-source snapshot and require trusted host authorization; stale expected revisions fail closed. This remains a draft-only operation and does not issue invoices or trigger accounting effects. See [Billing M20 invoice draft revision control](../../../Docs/capabilities/finance/BILLING_INVOICE_DRAFT_REVISION_CONTROL_M20.md).
