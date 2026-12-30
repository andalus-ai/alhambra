# ky_billing_domain

Flutter-independent Billing domain contracts. This package depends on the shared
`ky_money` value primitive and deliberately has no Flutter, Riverpod, routing,
database or provider SDK dependency.

## Current contract

`BillingInvoiceMoneyTotals` is an immutable invoice-level monetary snapshot:

- subtotal, discount, tax and total are exact `Money` values;
- all amounts must use the same currency;
- amounts cannot be negative and discount cannot exceed subtotal;
- total must reconcile exactly as subtotal minus discount plus tax;
- serialization is versioned and rejects unknown fields, unsupported versions
  and floating-point Money coefficients.

The model stores calculated values; it does not calculate line items, quantity,
tax jurisdiction, tax basis, tax evidence, FX conversion, or posting.

## Compatibility boundary

This package does not convert legacy Billing `double` values. A migration must
supply an explicit currency and source decimal representation, preserve the
historical payload, and be covered by versioned import/export and backup/restore
fixtures before a legacy field or payload is changed.

The existing `ky_billing` Flutter package remains a legacy migration source.
Its package manifest, public barrel, host route dependencies and durable
repositories require separate remediation. This domain contract is additive
and is not yet wired into the legacy UI or issue-outbox flow.


## Issued invoice snapshot contract (M2-E3)

`BillingInvoiceSnapshot` is the immutable, version-1 issue-time document
evidence envelope. It freezes invoice identity and tenant/legal-entity scope,
invoice number and dates, seller and bill-to parties, optional payer/recipient/
beneficiary/provider/sponsor parties, postal/registration identity, line
descriptions and canonical quantity strings, exact line amounts, invoice
totals, tax evidence, rounding-policy code and document locale/terms.

The contract strictly validates its JSON shape and schema version. Exact
`Money` values use the shared coefficient/currency/scale codec. Line
subtotal/discount/tax/total values must reconcile to invoice totals, and tax
evidence amounts must reconcile to the invoice tax amount.

This is a snapshot/value contract, not an issue workflow. It does not compute
quantity × price, allocate discounts, calculate tax, infer legal requirements,
select a rounding policy, determine tax jurisdiction, convert FX, post AR/GL,
or authorize issuance. Tax facts are supplied by the Tax capability/source and
preserved by Billing. Corrections remain separate credit/debit/cancellation
business records; issued snapshots are never edited.

The canonical quantity is a positive decimal string, not a binary float.
The unit price and already-calculated line amounts are stored independently;
the contract intentionally does not recompute them because quantity precision
and rounding stage belong to the upstream pricing/tax calculation contract.


## Billable source snapshot contract (M18)

`BillingBillableSourceSnapshot` is an immutable, version-1 commercial source
envelope. It records stable source system/type/ID/revision, tenant and legal
entity, pricing timestamp and policy version, content fingerprint
algorithm/value, seller and bill-to, exact line amounts, invoice-compatible
totals and tax evidence.

It reuses the existing shared `Money`, invoice line, party, totals and tax
evidence types. It requires an explicit source revision, enforces one currency,
reconciles line amounts and tax evidence exactly, and rejects unknown JSON
fields and unsupported versions. It does not calculate pricing/tax, verify
canonical fingerprint bytes, create an invoice, or mutate the source.


## Invoice draft snapshot contract (M19)

`BillingInvoiceDraftSnapshot` freezes the exact M18 billable source snapshot
and draft-owned document preferences (rounding policy code, locale, payment
terms and due date) under a stable draft ID and tenant/legal-entity scope.
It is versioned, strictly decoded and rejects source/scope mismatches. Draft
content is separate from issued invoice snapshots and does not allocate an
invoice number or perform calculations.
