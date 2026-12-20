# Passenger cancellation backend contract M17

## Status and ownership

This milestone defines a versioned Passenger-to-ride-service contract and a host-owned gateway port. It does **not** implement an HTTP adapter or claim that a ride backend endpoint exists. The repository currently contains only the in-memory ride matching adapter and no authoritative ride-cancellation API to integrate against. The route below is a proposed contract for backend review, not a verified deployed endpoint.

## Proposed operation

`POST /v1/rides/{rideId}/cancellation`

Required request header: `Idempotency-Key`, host-generated opaque key stable across retries of the same user intent. A new intent receives a new key.

Version 1 JSON body:

```json
{
  "schema_version": 1,
  "reason_code": "driver_taking_too_long",
  "requested_at": "2026-12-18T01:00:00.000Z"
}
```

The client deliberately does not send an initiator/actor field. The backend must derive actor identity and tenant/resource scope from authenticated server-side context and authorize cancellation against the ride's current state. Caller-supplied IDs or actor claims are not authorization.

## Response contract

A successful response returns a server-assigned cancellation ID, a typed status (`accepted` or `alreadyCancelled`), and authoritative recorded timestamp. An optional fee quote includes quote ID, amount in currency minor units, ISO 4217 currency code and expiry. The UI may display a fee only when a valid quote has been returned and must require reconfirmation if the quote expires or changes before commit.

## Idempotency and concurrency requirements

- Scope idempotency uniqueness to authenticated tenant + ride + operation key; persist the result atomically with the cancellation transition.
- Repeating the same key and equivalent request returns the original result. Reusing a key with a different payload returns a stable conflict code.
- Enforce a conditional state transition so arrival/completion cannot race with cancellation. Return a stable `rideNotCancellable` outcome when the server state disallows it.
- Cancellation record, state transition and outbox event must commit in one database transaction. Outbox delivery is at-least-once; consumers deduplicate by stable event ID.
- Record authoritative actor, reason code, server timestamp, tenant/resource identity and policy/fee decision. Never treat client requested timestamp as the audit timestamp.
- Fee quote creation and cancellation commit must be tied to a quote ID/revision and expiry; backend revalidates it during commit.

## Client contract implemented

- `RideCancellationCommand` validates ride and idempotency identity, serializes versioned locale-neutral reason data and exposes the idempotency header.
- `RideCancellationGateway` is the injected host adapter port; no concrete HTTP implementation is registered until the backend schema/authentication/error contract is confirmed.
- `RideCancellationReceipt` models server identity, status, timestamp and optional fee quote.
- `RideCancellationFailureCode` is a sanitized stable failure vocabulary; raw server/transport messages must not reach UI.
- The actor is omitted from request JSON so a client cannot assert its own authorization role.

## Explicit non-goals

No backend endpoint, database schema, payment/fee policy, outbox publisher or remote adapter is implemented in this milestone. The existing in-memory demo flow remains unchanged and must not be described as durable or server-authoritative. Integration requires the backend owner to ratify the proposed route/schema and provide auth, concurrency, fee and error semantics.

## Validation

Run Passenger `flutter gen-l10n` (no ARB changes), focused formatting, `flutter test test/ride_cancellation_api_contract_test.dart`, Passenger analysis and the full test suite. GitHub Actions is the validation source; no local Flutter/Dart SDK is available in this environment.