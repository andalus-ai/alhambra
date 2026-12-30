# ky_billing_domain

Flutter-independent Billing domain contracts. This package depends on the shared
`ky_money` value primitive and deliberately has no Flutter, Riverpod, routing,
database or provider SDK dependency.

## Current contracts

- `BillingInvoiceMoneyTotals`: exact, currency-consistent invoice totals with
  strict reconciliation and versioned serialization.
- `BillingInvoiceSnapshot`: immutable issue-time invoice document, party,
  line, amount and tax evidence.
- `BillingBillableSourceSnapshot`: immutable, version-1 commercial source
  evidence supplied by Commerce or another authorized capability.

The billable-source snapshot carries stable source system/type/ID/revision,
tenant and legal-entity scope, pricing timestamp and policy version, content
fingerprint algorithm/value, seller and bill-to snapshots, exact line amounts,
invoice-compatible totals and tax evidence. It reuses the existing Billing
Money, line, party and tax evidence value types rather than introducing
parallel representations.

## Source contract invariants

- Source revision is explicit; a resolver must never silently select "latest".
- Monetary values use shared exact `Money`; all lines and totals share one
  currency and reconcile exactly.
- Tax evidence amounts reconcile to source tax. Billing preserves evidence but
  does not calculate tax or decide jurisdiction.
- Source identity, tenant/legal entity, pricing policy version and content
  fingerprint are required.
- The fingerprint is evidence supplied by the trusted producer. The consumer
  must verify it against the canonical source payload using the declared
  algorithm; a non-empty string alone is not proof of integrity.
- This snapshot is not an invoice, order, payment, stock reservation or
  fulfillment commitment. It does not mutate the source system.

No legacy `double` conversion is provided. A source adapter must not treat
client-calculated totals or an unversioned mutable source as authoritative.
