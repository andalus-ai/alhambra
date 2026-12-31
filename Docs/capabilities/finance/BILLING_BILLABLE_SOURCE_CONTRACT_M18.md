# Billing Billable Source Contract — M18

**Status:** Additive, Flutter-independent source contract and authorized read port.
**Base:** M17 branch `docs/billing-m17-commerce-source-audit`.

## Decision

M18 adds the smallest versioned boundary for a capability such as Commerce to
supply a billable source to Billing. It does not couple Billing to Commerce
models, UI, Riverpod, checkout providers or persistence.

The source producer supplies an immutable, exact-revision commercial snapshot.
Billing preserves it and can later compose it into an invoice draft/issue
workflow. Reading a source does not create an invoice, order, payment, stock
reservation or fulfillment commitment.

## Added contracts

- `BillingBillableSourceSnapshot` in `ky_billing_domain`: source system/type/ID/revision,
  tenant/legal entity, pricing timestamp and policy version, fingerprint
  algorithm/value, seller/bill-to, exact line values, totals and tax evidence.
- `BillingBillableSourceReference` in `ky_billing_application`: explicit
  version-specific source locator; "latest" is intentionally unsupported.
- `BillingBillableSourceReader`: host-injected read/authorization port that
  resolves the exact source revision under trusted `BillingScope`.

The implementation reuses `Money`, `BillingInvoiceMoneyTotals`,
`BillingInvoiceLineSnapshot`, `BillingInvoicePartySnapshot` and
`BillingInvoiceTaxEvidence`. No second money, line, party or tax model is
introduced.

## Invariants

1. Source identity and revision, tenant, legal entity, pricing policy version,
   fingerprint algorithm and fingerprint value are mandatory.
2. Exact source revision is required; retries cannot silently resolve a newer
   mutable source.
3. All line values and totals use one currency and reconcile exactly.
4. Tax evidence uses the same currency and reconciles exactly to source tax.
5. Seller and bill-to roles are validated; collections are immutable.
6. The host resolves trusted actor/tenant/legal-entity scope and authorizes
   source access. Scope values are not grants.
7. The reader must fail closed for missing, inaccessible, stale or
   cross-scope source records.
8. Fingerprint canonicalization and verification remain the trusted source
   adapter's responsibility. The schema carries the declared algorithm and
   fingerprint; a non-empty fingerprint is not itself proof of integrity.

## Deliberate non-goals

No Commerce adapter is added until the exact Commerce source contract and
canonical fingerprint bytes are verified. No invoice draft coordinator is
added because the current Billing application surface has an issuer but no
draft lifecycle contract. No automatic conversion from legacy floating-point
Billing or Commerce models is allowed. No source mutation, checkout, payment,
inventory reservation, tax calculation, AR allocation or GL posting is
performed here.

## Validation

Focused domain tests cover versioned round-trip, unsupported versions,
unknown fields, line/tax reconciliation and required scope/revision values.
Flutter formatter, analyzer and tests are not claimed locally; CI is the
validation gate for this PR.
