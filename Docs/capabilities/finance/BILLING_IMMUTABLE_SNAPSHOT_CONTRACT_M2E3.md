# Billing Immutable Invoice Snapshot — M2-E3

**Status:** Domain contract and strict codec implemented; no production issuance/persistence workflow is enabled.

## Contract boundary

`ky_billing_domain` now exports `BillingInvoiceSnapshot` and supporting immutable value contracts. The package remains pure Dart and depends only on the shared `ky_money` primitive.

The snapshot captures issue-time evidence:
- Invoice ID, tenant ID, legal entity ID, issued invoice number and issue/due dates.
- Seller and bill-to party snapshots, plus distinct optional payer, recipient, beneficiary, provider and sponsor roles.
- Party IDs, display names, registration identifiers and postal address values.
- Line IDs/descriptions, canonical positive decimal quantity strings, optional unit code, unit price and already-calculated subtotal/discount/tax/total.
- Exact invoice subtotal, discount, tax and total using `BillingInvoiceMoneyTotals`.
- Tax evidence IDs, jurisdiction/type codes, tax point, taxable base, tax amount, source policy version, optional rational rate and exemption/source references.
- Explicit rounding-policy code, locale, payment terms and source reference.

## Invariants

- Invoice identity and tenant/legal-entity scope are required.
- Seller and bill-to roles are mandatory and distinct; optional party roles cannot duplicate them or each other.
- Line IDs and tax evidence IDs are unique within the snapshot.
- Quantities use canonical decimal strings, never floating-point values.
- Every line uses the invoice currency and reconciles `subtotal - discount + tax = total`.
- The sum of line subtotal, discount, tax and total values must exactly match the invoice totals.
- Tax evidence amounts use the invoice currency and sum exactly to invoice tax.
- JSON is strict and versioned. Unknown fields, unsupported versions and malformed Money values fail closed.
- Dates are normalized to UTC when represented in the snapshot.

## Ownership and deliberate non-goals

Billing freezes facts; it does not invent them. Pricing/commerce/project source domains provide billable facts. Tax or an authorized tax source provides tax evidence. Billing does not decide jurisdiction, tax rate, exemption eligibility, discount allocation, quantity × unit-price calculation, FX conversion or rounding policy. The snapshot stores the already-calculated values and a rounding-policy identifier.

This contract does not allocate invoice numbers, authorize actors, issue invoices, persist records, create AR balances, post GL journals, execute payments or dispatch outbox events. Invoice issuance must later atomically coordinate number reservation, snapshot, idempotency, audit and outbox under trusted tenant/legal-entity scope.

Issued snapshots remain immutable. Corrections are linked credit/debit notes or governed cancellation records, not in-place snapshot updates.

## Validation

Tests cover strict versioned round-trip, exact Money values, unknown-field/version rejection, line-total reconciliation, canonical quantity validation, tax-evidence reconciliation and party-role uniqueness. The Finance Money/Billing workflow is configured for Dart 3.12.0 and stable. CI results must be checked after Actions completes; no local Dart SDK is available in the implementation environment.
