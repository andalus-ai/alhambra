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
