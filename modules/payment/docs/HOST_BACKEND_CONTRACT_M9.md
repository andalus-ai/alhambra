# Numou as the default host integration

For Andalus products, Numou is the default backend/service platform. Alhambra remains a neutral client and UI framework: it must not embed Numou's Java, Quarkus, persistence or transport implementation in Payment Core or UI. A dedicated optional adapter/composition layer connects the two.

Alternative backends are supported only as explicit host configurations or injected implementations. They do not replace Numou as the default path.

## Numou service audit (repository state inspected for M10 planning)

The Numou Finance repository currently contains a newer provider-neutral Payment API:

- `PaymentApplicationPort` with `createOrGet`, tenant-scoped `find` and idempotent refund request operations.
- `CreatePaymentObligation`, `PaymentObligation`, `RequestPaymentRefund` and `RefundOperation` contracts.
- `PaymentRequestFingerprint` for semantic request fingerprinting.
- `VerifiedPaymentOutcomePort` separated from consumer commands so only trusted provider adapters/workers can apply verified outcomes.
- `PostgresPaymentApplicationAdapter` persists payment/refund records, idempotency fingerprints and outbox events transactionally.
- `PaymentTenantAuthorizationPort` is an injected host authorization seam.
- A PostgreSQL outbox relay supports leased batch claims, retries and at-least-once delivery.

However, the current public integration surface is not yet ready for Alhambra to call as a production service:

1. `numou-payment-rest` currently exposes a legacy `PaymentResource` backed by the older `PaymentService`; it does not expose the newer `PaymentApplicationPort` contract.
2. The REST module's declared dependencies do not wire the newer `numou-payment-api` and `numou-payment-postgres-adapter` path into that resource.
3. The inspected Payment API has no published versioned HTTP/JSON contract or generated client schema.
4. `PaymentTenantAuthorizationPort` is an extension point; no concrete trusted identity/tenant implementation was found in the inspected Payment module.
5. The existing legacy webhook resource does not apply a verified outcome through `VerifiedPaymentOutcomePort`; its current handler only performs a partial signature check and logs a success response.

Therefore Alhambra must not target the legacy `/api/payments` resource and treat it as equivalent to the new API. Nor should it invent endpoints or treat the Java port as remotely callable.

## M10 integration sequence

1. In Numou Finance, expose the existing `PaymentApplicationPort` through a versioned transport contract (REST or gRPC selected by the Numou service architecture), with tenant/actor identity derived from trusted authentication context.
2. Wire the production PostgreSQL adapter and concrete `PaymentTenantAuthorizationPort` implementation in the Numou composition root. Fail closed if tenant authorization is not configured.
3. Keep `VerifiedPaymentOutcomePort` inaccessible to ordinary client callers; expose it only to provider webhook/worker adapters after provider-specific verification.
4. Publish OpenAPI/protobuf schema and stable error/idempotency semantics; add contract tests for auth, tenant isolation, duplicate requests, fingerprint conflicts, status queries, refunds and event reconciliation.
5. Implement an optional Alhambra Numou adapter from that published contract. Map Numou's durable obligation state into Payment Core without pretending the two models have identical lifecycle semantics.
6. Keep provider presentation separate: a Stripe Flutter PaymentSheet adapter may request an ephemeral session only from a trusted Numou-backed provider integration. The client never receives provider secret credentials.
7. Route verified settlement events into Numou Finance's ledger/accounting boundary. Do not credit the Alhambra wallet from a client callback.

## Ownership and mapping

| Alhambra client concept | Numou default owner/boundary |
| --- | --- |
| PaymentRequest / idempotency key | Versioned Numou Payment application command |
| PaymentAttempt | Numou PaymentObligation snapshot; map IDs/status explicitly |
| PaymentGateway | Alhambra adapter calling Numou's trusted payment service |
| Saved display method | Numou payment-method/instrument service; never use display metadata as charge authorization |
| Provider callback | Numou trusted provider adapter → VerifiedPaymentOutcomePort |
| Wallet balance / top-up posting | Numou Finance wallet/ledger boundary |
| Tenant and actor | Numou trusted identity/security context; never client-supplied scope |

Numou's `PaymentObligation` currently models a server-side obligation and exposes `actionUri`; it is not yet a direct equivalent of Alhambra's provider-specific `PaymentAttempt` or Stripe PaymentSheet session. The adapter must not synthesize a client secret from an action URI. A dedicated trusted provider-session operation may be needed in the published Numou transport contract.

## Acceptance gate

Do not mark Numou integration complete until the published service contract, trusted identity/tenant binding, durable adapter wiring, provider outcome processing, Finance settlement mapping and cross-repository contract tests are available. Until then, the Numou default is an explicit architecture decision and a planned integration path—not a claim that live payment processing already works.

# Payment host/backend integration contract — M9

## Status and scope

This document defines the host/backend acceptance contract for Alhambra Payment. It is transport- and provider-neutral. It does **not** prescribe HTTP routes, a database schema, a webhook framework or a deployable backend.

M9 hardens the existing Stripe Flutter adapter at its host boundary and records the server responsibilities that a product backend must implement before enabling real payments. The existing PaymentGateway and StripePaymentBackend ports remain the public integration seams; this milestone does not add a competing backend SDK or duplicate payment domain model.

## Existing ownership

| Concern | Canonical owner |
| --- | --- |
| Exact amount and currency | ky_money / Finance shared Money |
| Payment instrument and attempt contracts | alhambra_payment_core |
| Payment status transition policy | alhambra_payment_core (client-side consistency only) |
| Stripe PaymentSheet presentation | Optional alhambra_payment_stripe_flutter adapter |
| Authentication, tenant/actor scope and authorization | Product host identity/security backend |
| Provider credentials, tokenization and provider API calls | Trusted payment backend |
| Durable payment state, idempotency and webhook processing | Trusted payment backend |
| Wallet balance and posted ledger movement | Finance backend / ledger owner |
| Screen state, localization and user intent | Product host / optional Payment UI |

Payment attempts are not wallet transactions. A captured provider payment is not, by itself, permission for a mobile client to credit a wallet or create an accounting entry.

## Host command/query contract

The existing StripePaymentBackend port represents these semantic operations:

- createSession(PaymentRequest) — authenticate and authorize the caller; validate the selected instrument and amount against server-owned records; enforce idempotency; create or recover one durable attempt and provider session; return the matching attempt and short-lived presentation material.
- fetchAttempt(attemptId) — return the current authorized, durable attempt snapshot. Never return a client-supplied status as authoritative.
- cancelAttempt(attemptId) — request cancellation/void through the backend and provider where applicable; return the backend's current attempt snapshot. Cancellation can race with authorization/capture and must be resolved against provider events and durable state.

These are semantic operations, not a commitment to a particular REST path or request encoding. A host may expose them through HTTP, RPC, a service boundary or another authenticated transport.

### Request identity

For one logical payment command, the host must bind the idempotency identity to at least:

- authenticated tenant and merchant/account scope;
- authenticated actor or service principal;
- stable client-generated idempotency key;
- operation kind;
- amount in exact minor units and currency;
- canonical instrument reference;
- business reference / order / invoice / wallet top-up intent where applicable.

The same key and same normalized command must return the original attempt/result. Reusing the key with a different command must return a deterministic idempotency conflict and must not create a second provider operation. Authenticate and authorize the caller before looking up or returning an idempotent result. Never accept tenant or actor scope from an untrusted request body.

The client must reuse the same key when retrying the same logical command after timeout or uncertain network outcome. It must generate a new key only for a genuinely new business command. A request retry must not create a second charge.

### Instrument and token boundary

- Card/bank credentials are collected only through a provider-controlled tokenization or hosted collection flow.
- The backend validates ownership, tenant scope, provider, allowed usage and reusable/one-time semantics of the opaque instrument reference.
- PaymentInstrument.providerReference is an opaque backend/provider reference. It is not a PAN, CVV, client secret, publishable key or authorization proof.
- A saved-method label, brand and last-four value are display metadata only. They cannot be used to charge.
- Provider tokens and client secrets are never written to local preferences, analytics, crash reports or ordinary application logs.
- The backend controls instrument enrollment, replacement, revocation and default selection.

### Authoritative state and provider events

- The backend owns durable attempt status and independently enforces legal transitions. PaymentLifecycle is a client-side consistency helper, not server authorization.
- Provider API responses and verified provider webhooks are reconciled into one durable attempt. Verify webhook signatures using the provider's official mechanism and the correct endpoint secret.
- Deduplicate provider events by provider account + provider event identifier. Persist event receipt and resulting state change atomically or through a transactional inbox/outbox design.
- Handle duplicate, delayed, out-of-order and retried events. Do not regress a terminal or newer state because an older event arrived later.
- Return attempt snapshots with stable attempt ID, exact amount/currency, instrument ID, status, timestamps and safe failure information. Do not expose provider secrets or raw webhook payloads to the app.
- A PaymentSheet success/dismissal callback is not settlement evidence. The adapter must refresh the attempt from the backend; hosts must continue reconciling asynchronous provider events after the app closes.

### Finance settlement boundary

- Payment owns attempts and provider orchestration; Finance owns wallet balances, receivables/payables and posted ledger movements.
- The payment backend emits an explicit, durable settlement instruction/event only after the required provider state is verified (for example, captured/settled according to the chosen payment method).
- Finance validates the business reference, tenant, currency, amount, account mapping and settlement identity before posting.
- Use a stable settlement identity such as payment attempt + settlement operation, with durable deduplication in the Finance posting boundary. Retries must return the original posting result, not create a duplicate ledger movement.
- Refunds, reversals, chargebacks, fees and partial captures/refunds require explicit, separately identified Finance postings. Do not infer them from a generic captured boolean.
- Never update a wallet balance from Passenger, Payment UI, a PaymentSheet callback or a local optimistic cache.
- Reconciliation jobs must compare provider-side settlement evidence with Payment attempts and Finance postings, and surface unmatched/mismatched records for controlled repair. Do not silently synthesize ledger entries.

## Required failure semantics

A host integration must distinguish at least:

- authentication/authorization failure;
- instrument unavailable, revoked or not owned by the caller;
- idempotency conflict (same key, different normalized command);
- business validation failure (amount, currency, order state or limits);
- provider decline / provider rejection;
- pending or indeterminate outcome (retry by querying the same attempt; do not create a new charge);
- cancellation requested but not yet confirmed;
- provider/backend unavailable;
- settlement posting pending or failed after provider capture.

Do not translate timeout or unknown outcomes into failed unless the backend has authoritative evidence. Preserve the attempt identifier so the host can reconcile.

## Security and operational acceptance gate

A product must not enable live payment processing until its backend demonstrates:

1. authenticated actor and trusted tenant/merchant resolution on every operation;
2. ownership and permission checks for instruments, attempts, orders and settlement references;
3. durable idempotency under concurrent duplicate requests and process restart;
4. server-held provider credentials and provider-side tokenization;
5. signature verification, event deduplication and out-of-order webhook handling;
6. durable attempt transitions and safe query/retry after client disconnect;
7. Finance settlement deduplication and explicit refund/reversal mapping;
8. audit trail, correlation IDs, redacted logs, metrics, alerting and reconciliation;
9. tenant isolation, concurrency, restart/replay and failure-injection tests against the real persistence/provider adapter.

Mocks and adapter unit tests prove client behavior only. They do not prove backend authorization, provider verification, database isolation, durable idempotency, PCI scope or ledger correctness.

## M9 implementation in this repository

- Kept PaymentGateway and StripePaymentBackend as the existing public ports.
- Added runtime checks in StripePaymentGateway for request/session idempotency identity, instrument identity, non-empty ephemeral presentation data and requested attempt ID consistency on fetch/cancel.
- Added adapter tests for mismatched idempotency identity, mismatched attempt identity and blank client secrets.
- No backend endpoint, server implementation, database, webhook receiver, provider secret or Finance posting implementation is fabricated in Alhambra.

## Next integration decision

Before implementing a concrete backend adapter, select the actual product/service that owns payment processing and inspect its identity, tenant, transaction, persistence, outbox and Finance integration capabilities. If no suitable authoritative host exists, keep the integration port-only; do not add a generic mock backend and label it production-ready.
