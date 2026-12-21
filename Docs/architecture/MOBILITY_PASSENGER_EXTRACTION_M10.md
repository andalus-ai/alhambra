# Passenger / Payment extraction — M10

## Objective

Audit the real Numou service and security contracts before creating Alhambra's default Numou payment adapter. M10 is an integration-readiness milestone, not a claim that a production HTTP API is already available.

## Decision

Numou remains the default backend/service integration for Alhambra Payment. Alhambra Payment Core and UI remain transport-neutral and provider-neutral. The concrete adapter must target a versioned Numou service contract and use Numou's verified security context; alternative hosts remain injectable.

## Verified Numou boundaries

Repository inspection on 2026-12-21 confirmed the following current contracts:

- `andalus-ai/numou-security` exposes `CurrentPrincipalContextPort` from its Security SPI. Its `VerifiedPrincipalContext` contains the authenticated principal and resolved `TenantId`; the contract explicitly forbids rebuilding identity from request headers, raw JWT claims, display names or caller-supplied values.
- The Security adapter's `CurrentPrincipalContextAdapter` projects the request-scoped `CurrentSecurity` context into that SPI. `CurrentSecurity.require()` fails when there is no authenticated, tenant-resolved request context.
- `andalus-ai/numou-finance` already defines `PaymentApplicationPort` for create-or-get, tenant-scoped lookup and refund requests. Its documentation requires tenant authorization, durable idempotency and concurrency-safe state transitions.
- `PostgresPaymentApplicationAdapter` implements `PaymentApplicationPort` and `VerifiedPaymentOutcomePort`. It persists obligations, idempotency fingerprints and outbox records transactionally. Provider execution and verified provider-state transitions are deliberately separate.
- The PostgreSQL adapter requires a host-provided `PaymentTenantAuthorizationPort`. The port documentation requires authorization from trusted host security context and rejects trusting an HTTP tenant field alone.
- The current `numou-payment-rest` `PaymentResource` still uses the legacy `PaymentService` / entity-based API at `/api/payments`. It does not expose or compose the newer `PaymentApplicationPort` and PostgreSQL adapter. Do not treat this legacy route as the new Alhambra integration contract.

## Integration rules

1. Derive principal and tenant from Numou Security's `CurrentPrincipalContextPort` at the trusted service boundary.
2. Compare/authorize the requested tenant against the verified tenant context before invoking payment application operations. Fail closed if context is absent or does not match.
3. Do not accept actor identity, tenant identity, merchant authorization or provider status as trusted values from the mobile client.
4. Keep the transport contract versioned and independent of Java implementation classes. Map Alhambra's core request/attempt values at the adapter boundary.
5. Keep provider credentials, payment session creation, webhook signature verification, event deduplication, reconciliation and durable state transitions server-side.
6. Keep wallet balance and ledger posting in Numou Finance Wallet/Accounting. A successful provider event is not itself permission for the client to credit a wallet.
7. Make the Numou adapter the default host composition, while retaining explicit alternate backend injection for non-Numou deployments.

## Readiness gaps

- No versioned REST/gRPC transport for the newer `PaymentApplicationPort` was found in the current Payment REST module; the gRPC module remains an unimplemented placeholder.
- The PostgreSQL adapter's authorization port is currently a host-provided SPI; its integration with the published Numou Security SPI is not wired in the payment runtime.
- The REST module currently depends on the legacy Payment Core/Method/Gateway modules rather than composing the newer API and PostgreSQL application adapter.
- The Finance root POM declares Quarkus 4.0.2, while the nested `payment/pom.xml` still sets a Quarkus 3.15.1 property and imports that BOM. Resolve this version boundary before declaring the payment runtime Quarkus 4 compatible.
- No end-to-end evidence yet demonstrates authenticated tenant isolation, payment idempotency over HTTP, provider webhook replay handling and Finance settlement deduplication in one deployed composition.

## M10 acceptance

- [x] Inspect the current Numou Security principal/tenant SPI.
- [x] Inspect the Numou Payment application and PostgreSQL ports.
- [x] Confirm the current REST endpoint is legacy and does not expose the new application port.
- [x] Record the Quarkus payment-module version mismatch as an integration blocker.
- [ ] Numou exposes a versioned transport for the new Payment application contract.
- [ ] Numou wires trusted tenant authorization from the Security SPI.
- [ ] Runtime composition wires the PostgreSQL adapter and durable outbox.
- [ ] Contract tests prove tenant isolation, concurrent idempotency and verified event replay.
- [ ] Alhambra ships an optional Numou adapter and uses it as the default host composition.

## Next milestone

M11 belongs first in `andalus-ai/numou-finance`: implement the versioned transport and runtime composition around the existing `PaymentApplicationPort`, wire tenant authorization from Numou Security's verified context, and add contract tests. Only after that contract is published should Alhambra add the concrete `modules/payment/adapters/numou` package. This avoids inventing an endpoint or binding Alhambra to an unfinished server implementation.

## Validation

This milestone is a source-level cross-repository architecture audit and documentation change. It does not claim Maven, Quarkus, Dart or Flutter test execution, nor production payment readiness.
