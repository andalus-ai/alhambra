# Billing Application Read Contract — M2-D3

**Status:** Additive, read-only application contract. No legacy model migration or persistence adapter is included.

## Why this boundary exists

The legacy Billing package currently mixes Flutter UI, Riverpod state, routing, demo repositories and domain/application logic. Its invoice and issue payloads still use `double`. The exact totals contract in `ky_billing_domain` is safe as a new value contract, but it is not a complete host-facing application API.

M2-D3 introduces a small pure-Dart read boundary that a future plugin can consume without depending on the legacy package.

## Package

`modules/finance/ky_billing_application`

Direct dependencies:
- `ky_billing_domain` for validated exact invoice totals.
- `ky_money` as a direct dependency for consumers/tests that work with Money values.

No Flutter, Riverpod, GoRouter, database, network, device or plugin-runtime dependency is introduced.

## Public contracts

### `BillingScope`

Carries `tenantId`, `legalEntityId` and `actorId`. The host resolves these from authenticated context. They are not sourced from route/query parameters, local tenant selection, invoice payloads or navigation visibility.

### `BillingInvoiceSummary`

A read-only invoice projection containing stable invoice identity, tenant/legal-entity identity, issue date, opaque status code and `BillingInvoiceMoneyTotals`. Opaque status avoids prematurely freezing the legacy enum or mapping unknown stored values to a fallback.

The `belongsTo(scope)` check supports defense-in-depth at the composition boundary. It does not replace query filtering or authorization inside the implementation.

### `BillingInvoiceReader`

A host-injected read port. Implementations must authorize the actor and constrain reads by both tenant and legal entity. The interface intentionally makes no claim about storage durability, pagination, transport or freshness.

## Security requirements

- Missing trusted scope or denied authorization fails closed.
- The reader enforces authorization at the application boundary; widgets and navigation visibility are not security controls.
- Query predicates must include tenant and legal entity.
- Returned rows must be checked against the requested scope; mismatches are rejected by the host composition.
- A scope object identifies the trusted context but does not itself grant permission.

## Explicitly not migrated

No adapter is provided from legacy `BillingInvoice`, `BillingInvoiceDraft`, `BillingInvoiceIssuePlan`, payment schedules or issue payloads. These still contain binary floating-point fields. Currency, scale, historical rounding and tenant/legal-entity ownership cannot be safely inferred from the current DTOs.

This package does not implement invoice creation/issuance, invoice numbering, tax calculation, AR, payment, outbox, persistence, sync, status transitions or UI.

## Tests and validation

Contract tests cover required scope and invoice identity fields, tenant/legal-entity matching and exact Money totals. CI is extended to run format, analyze and tests on Dart 3.12.0 and stable.

This PR's CI result must be checked before treating the package as validated. The separate `ky_billing_domain` formatter failure from the previous milestone remains an independent issue.
