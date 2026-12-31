# ky_billing_application

Flutter-independent application contracts for composing Billing into Alhambra hosts.

## Current surface

- `BillingScope`: authenticated actor, tenant and legal-entity identity resolved by the host.
- `BillingInvoiceSummary`: read-only invoice projection with exact `BillingInvoiceMoneyTotals`.
- `BillingInvoiceReader`: host-injected invoice read port. Implementations must authorize the actor and constrain reads to both tenant and legal entity.

The package directly depends on `ky_billing_domain` and `ky_money`; it does not depend on Flutter, Riverpod, GoRouter, persistence SDKs, network clients or the Alhambra plugin runtime.

- `BillingInvoiceIssuer`, stable source idempotency identity, snapshot factory, authorization port and committed issue receipt define the transactional issue boundary. They are contracts only; no production coordinator is included.

## Draft lifecycle (M17–M21)

- M17–M20 define the Commerce billable-source boundary, immutable source snapshot, draft creation and revision history.
- M21 adds `BillingDraftApprovalCoordinator` with distinct submit/decision/withdraw authorization ports and a revision-bound approval state machine.
- Approval persistence is supplied through `BillingDraftApprovalStore`; the adapter must atomically append immutable events and compare-and-set the current state. This package does not grant roles or infer trusted identity.
- Approval is not issuance, numbering, tax/pricing calculation, AR/GL posting or payment execution.

## Deliberate limitations

The package defines read and issue application ports, not repository implementations or a complete Billing API. The issue port does not implement status transitions, number allocation, tax determination, AR allocation, payment execution, persistence, pagination or transport. A receipt is valid only after a host implementation commits the full transaction. The status code remains opaque so legacy unknown statuses are not silently mapped.

The legacy `ky_billing` models and issue payloads still use `double`. No automatic conversion or legacy DTO adapter is included. A host adapter must not expose legacy monetary values as authoritative exact totals.

## Host implementation requirements

1. Resolve `BillingScope` from trusted authenticated host context.
2. Enforce invoice-read authorization in the reader implementation.
3. Query by tenant and legal entity together.
4. Return only exact-money summaries and verify each returned summary belongs to the requested scope.
5. Fail closed on missing scope, denied access, unsupported records or persistence errors.

No default in-memory/demo reader or issuer is provided. Issue implementations must atomically reserve a scoped number, persist the immutable snapshot, idempotency receipt, audit and outbox in one host database transaction. Identical retries return the original receipt; changed-fingerprint retries conflict. See `Docs/capabilities/finance/BILLING_TRANSACTIONAL_ISSUE_CONTRACT_M2E4.md`.


## Billable source read port (M18)

`BillingBillableSourceReference` requires an exact source revision;
"latest" is intentionally unsupported. `BillingBillableSourceReader` is a
host-injected port that must authorize the actor, constrain reads by both
tenant and legal entity, and return only the requested revision. Missing,
stale, inaccessible and cross-scope records must fail closed. The reader is a
contract only; no Commerce adapter or invoice-draft coordinator is included.


## Invoice draft coordinator (M19)

`BillingInvoiceDraftCoordinator` authorizes draft creation, resolves the
exact M18 source revision, verifies tenant/legal-entity scope and delegates
canonical fingerprint verification before writing. It then calls the
create-or-replay `BillingInvoiceDraftStore` port. The host supplies all
authorization, source, verification, persistence and clock implementations.

A stable caller-allocated draft ID makes retries idempotent: identical
content replays the original draft; changed source evidence or terms conflict.
This use case creates drafts only; it does not issue invoices, reserve legal
numbers, calculate tax/pricing, mutate Commerce, allocate AR or post GL.

 
## Approval authorization integration (M24)

`BillingPolicyDraftApprovalAuthorizer` bridges the M21 command authorization
port to host policy evaluation and append-only authorization evidence. It
loads original submitter context from persisted history for the exact draft
revision, validates action/transition pairing, evaluates host policy, and
records both grants and denials before any state transition. Evidence is
correlated by the transition event ID. Audit persistence failures fail closed.

The host evaluator owns role/permission, membership, delegation and
separation-of-duties decisions; Billing does not assume a particular identity
provider or organizational rule. The audit adapter must be idempotent for
identical evidence IDs and reject changed-content reuse. Cross-database
atomicity requires a host-provided outbox or coordinated transaction adapter.
See `Docs/capabilities/finance/BILLING_APPROVAL_AUTHORIZATION_INTEGRATION_M24.md`.
