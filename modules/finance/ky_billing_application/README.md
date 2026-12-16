# ky_billing_application

Flutter-independent application contracts for composing Billing into Alhambra hosts.

## Current surface

- `BillingScope`: authenticated actor, tenant and legal-entity identity resolved by the host.
- `BillingInvoiceSummary`: read-only invoice projection with exact `BillingInvoiceMoneyTotals`.
- `BillingInvoiceReader`: host-injected invoice read port. Implementations must authorize the actor and constrain reads to both tenant and legal entity.

The package directly depends on `ky_billing_domain` and `ky_money`; it does not depend on Flutter, Riverpod, GoRouter, persistence SDKs, network clients or the Alhambra plugin runtime.

## Deliberate limitations

This is a read-only contract, not a repository implementation or a complete Billing API. It does not define invoice issuance, status transitions, numbering, tax determination, AR allocation, payment execution, persistence, pagination or transport. The status code remains opaque so legacy unknown statuses are not silently mapped.

The legacy `ky_billing` models and issue payloads still use `double`. No automatic conversion or legacy DTO adapter is included. A host adapter must not expose legacy monetary values as authoritative exact totals.

## Host implementation requirements

1. Resolve `BillingScope` from trusted authenticated host context.
2. Enforce invoice-read authorization in the reader implementation.
3. Query by tenant and legal entity together.
4. Return only exact-money summaries and verify each returned summary belongs to the requested scope.
5. Fail closed on missing scope, denied access, unsupported records or persistence errors.

No default in-memory/demo reader is provided.
