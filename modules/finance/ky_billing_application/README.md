# ky_billing_application

Flutter-independent application contracts for composing Billing into Alhambra hosts.

## Current surface

- `BillingScope`: authenticated actor, tenant and legal-entity identity resolved by the host.
- `BillingInvoiceSummary` and `BillingInvoiceReader`: scoped invoice read projection and port.
- `BillingInvoiceIssuer`: transactional issue boundary, stable source idempotency identity, authorization port and committed issue receipt.
- `BillingBillableSourceReference` and `BillingBillableSourceReader`: exact-revision source lookup and host-injected authorization/read port.

The billable-source reader resolves an immutable `BillingBillableSourceSnapshot`
from `ky_billing_domain`. Implementations must authorize the actor, constrain
the read to both tenant and legal entity, and return the exact requested source
revision. Missing, stale, inaccessible and cross-scope sources fail closed.
The host, not a route or client payload, supplies trusted `BillingScope`.

The package directly depends on `ky_billing_domain` and `ky_money`; it does
not depend on Flutter, Riverpod, GoRouter, persistence SDKs, network clients or
the Alhambra plugin runtime.

## Deliberate limitations

These are contracts only. No Commerce adapter, draft coordinator, persistence
implementation, source fingerprint canonicalizer, pricing engine, tax engine,
AR allocation, payment execution or transport is included. The next integration
step must define canonical fingerprint bytes and connect an authorized reader
to an invoice-draft workflow without making Billing depend on Commerce UI or
Riverpod packages.

Issue implementations must atomically reserve a scoped number, persist the
immutable snapshot, idempotency receipt, audit and outbox in one host database
transaction. Identical retries return the original receipt; changed-fingerprint
retries conflict. See `Docs/capabilities/finance/BILLING_TRANSACTIONAL_ISSUE_CONTRACT_M2E4.md`.
