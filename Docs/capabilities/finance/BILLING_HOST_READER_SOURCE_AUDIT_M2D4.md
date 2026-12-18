# Billing Host Reader Source Audit — M2-D4

**Status:** Source-backed blocker assessment. No production reader or persistence adapter is implemented by this milestone.
**Repository revision inspected:** `main` at `395f6f40776a0b991dea0e24d5e7cc05c6a99cfb`.
**Related contract:** [Billing application read contract M2-D3](BILLING_APPLICATION_READ_CONTRACT_M2D3.md).

## Decision

Do not implement a host-backed `BillingInvoiceReader` against the current legacy Billing sources. The inspected repository does not expose a durable invoice repository with both tenant and legal-entity isolation, authorization, and exact-money records. A reader built from the available sources would either expose demo/in-memory state or make unsupported assumptions about financial identity and amounts.

M2-D4 records the evidence and defines the next implementation gate. It deliberately does not create a fake repository, SQLite schema, default reader, or adapter from legacy floating-point DTOs.

## Source evidence

### 1. Invoice identity is insufficient for the read scope

`modules/finance/ky_billing/lib/billing/models/billing_invoice.dart` defines:
- `id`
- `tenantId`
- `double amount`
- `date`
- `BillingInvoiceStatus status`

It has no legal-entity/company identity, currency, decimal scale, immutable issued snapshot, or exact-money totals. The D2-D3 application contract requires tenant and legal entity together and uses `BillingInvoiceMoneyTotals`; there is no safe mapping from this legacy model.

`BillingInvoiceDraft` likewise carries tenant ID and a `double amount`, with line items whose monetary values are also legacy numeric fields. `BillingInvoiceIssueCommand` exposes a `double total` and serializes subtotal, discount, tax, total and line-item numeric fields as JSON numbers. Those values cannot be promoted to exact Money without source currency, scale, rounding and provenance rules.

### 2. Available invoice creation is demo-only

`modules/finance/ky_billing/lib/billing/repositories/billing_invoice_create_repository.dart` defines a create port but its supplied implementation is `DemoBillingInvoiceCreateRepository`. It waits for a configurable delay and constructs a new `BillingInvoice` in process. It does not prove durable storage, transactionality, uniqueness, authorization or a committed invoice record.

### 3. Available issue outbox is process-local

`modules/finance/ky_billing/lib/billing/repositories/billing_invoice_issue_outbox_repository.dart` supplies `InMemoryBillingInvoiceIssueOutboxRepository`, backed by a local `Map`. Its fetch filter supports tenant ID but not legal entity or actor authorization. It is not durable across process restarts and does not establish a transactional invoice/outbox boundary.

### 4. Prior persistence inventory corroborates the gap

The source-backed [Billing dependency and persistence audit M2-C](BILLING_DEPENDENCY_AND_PERSISTENCE_AUDIT_M2C.md) records no durable Billing persistence adapter in the inspected `ky_billing` source tree. The candidate scanner is lexical and cannot prove that no external or dynamically configured storage exists; however, no such host adapter or contract has been identified in this repository evidence.

The separate `ky_accounting_sqlite` package is an Accounting posting adapter. Its existence does not make it an invoice repository and it must not be repurposed as Billing persistence without a separately designed Billing schema, ownership boundary and transaction contract.

## M2-D4 outcome

- Keep `BillingInvoiceReader` as a host-injected port only.
- Do not add a default in-memory or demo reader.
- Do not adapt legacy `BillingInvoice` or issue payloads into exact Money summaries.
- Do not infer legal entity from tenant, UI selection, route state, account profile or invoice attributes.
- Do not treat navigation visibility as authorization.
- Do not use the Accounting SQLite adapter as an implicit Billing store.
- Keep the optional `ky_billing_plugin` deferred until a real reader can be supplied by the host.

## Acceptance requirements for the next implementation

A source-backed reader may be implemented only after the host identifies a durable Billing data source and supplies all of the following:

1. **Trusted scope:** authenticated actor, tenant and legal-entity identity resolved by the host; no scope from route parameters or invoice payloads.
2. **Authorization:** an application-level invoice-read authorization decision for the actor and requested tenant/legal entity; missing or denied permission fails closed.
3. **Persistence contract:** documented database/schema, stable invoice ID, tenant and legal-entity columns, transaction/isolation behavior, indexes and migration ownership.
4. **Exact money:** persisted currency and exact coefficient/scale (or another reviewed exact representation), with explicit historical rounding and tax provenance. Ambiguous legacy numeric records are quarantined, not guessed.
5. **Lifecycle compatibility:** versioned status mapping; unknown values remain visible as unsupported/quarantined and are never silently mapped to pending.
6. **Read isolation:** query predicates constrain tenant and legal entity together; returned rows are checked against scope as defense in depth.
7. **Failure behavior:** storage, authorization, corruption, unsupported schema and partial-read errors are observable and fail closed, never translated to an empty successful result.
8. **Tests:** same-tenant cross-entity denial, cross-tenant denial, unauthorized actor, missing scope, corrupted/unknown records, exact-money round trips, pagination consistency (when introduced), and persistence restart/recovery.
9. **Operational evidence:** backup/restore and migration fixtures, transaction guarantees, audit trail, and explicit distinction between draft, issued and posted records.

Once these gates are met, implement a host adapter behind `BillingInvoiceReader`; then integrate the optional plugin through the existing `AlhambraPlugin` / `PluginContext` runtime. Do not add another plugin manager or route registry.

## Validation and limitations

This milestone is a repository source audit and architecture decision. It does not claim runtime database inspection, external-host discovery, authorization tests, Dart formatter/analyzer/test execution, or a production data-source implementation. The source paths above were fetched from the audited repository revision. The existing M2-D3 CI workflows remain independent validation gates.
