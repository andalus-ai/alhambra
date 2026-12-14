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


## Status decoding safety

Use `parseBillingInvoiceStatusStrict` at persistence and integration boundaries. It throws a `FormatException` for unknown values. Use `tryParseBillingInvoiceStatus` when an explicit nullable result is preferable. The deprecated legacy parser preserves the historical unknown-to-`pending` fallback only for compatibility; do not use it for new persistence readers or authoritative decisions.

These guards do not replace exact monetary arithmetic. Legacy `double` field and serialization shapes remain unchanged pending a separately reviewed, versioned migration to the shared `ky_money` package.
