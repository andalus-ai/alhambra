# Cart Persistence Contract (M4)

**Status:** normative design contract for Cart persistence adapters.  
**Applies to:** `alhambra_commerce_cart_application` transaction/query ports and optional persistence adapters.  
**Does not make:** the pure-Dart Cart domain responsible for storage, audit infrastructure, event transport, or pricing.

## 1. Ownership and boundaries

- Cart owns the lifecycle of a cart aggregate, line identity, Product/variant references, quantities, line attributes, and aggregate revision.
- Product owns Product master data. Pricing/Finance own price, Money, tax, discounts, and monetary totals. Inventory owns availability and reservations. Checkout, Payment, Order, and Fulfillment remain independently selectable capabilities.
- The Cart persistence adapter owns durable Cart snapshots, idempotency receipts, and the atomic write boundary for Cart mutation, audit record, and outbox event.
- The host owns authentication, authorization policy, database lifecycle, encryption/key management, clock source, and event delivery.
- The Cart domain must not depend on Sembast, Flutter, Riverpod, or a concrete database.

## 2. Trusted scope

Every read and mutation is constrained by host-derived:

`tenantId + workspaceId + principalId`

The scope is never accepted from a Cart command DTO or browser/plugin payload. Storage queries must constrain by tenant and workspace; principal is retained as actor/security context and must be checked against host policy. A cart identity is unique within its tenant/workspace scope, not globally assumed unique.

An adapter must fail closed if required scope is missing or malformed. Cross-tenant and cross-workspace lookups must not reveal whether another scope's cart exists.

## 3. Aggregate and revision semantics

- A cart snapshot is an immutable projection with a non-negative, monotonically increasing integer revision.
- Every successful state-changing operation increments revision exactly once.
- A no-op operation must have an explicitly documented policy; the default is to avoid writing a new revision or event when the resulting state is identical.
- Commands carry `expectedRevision`. For a new idempotency key, the adapter compares it with the current revision inside the same transaction as the mutation.
- A revision mismatch returns `CartRevisionConflict`; it must not partially update the cart, audit, outbox, or idempotency receipt.
- Missing cart/line and invalid state are distinct domain/application errors, not silently converted into empty-cart success.

## 4. Idempotency

The uniqueness scope is:

`tenantId + workspaceId + cartId + operation + idempotencyKey`

The receipt stores at least:
- canonical payload fingerprint and fingerprint version;
- operation and aggregate identity;
- committed resulting revision;
- the immutable result snapshot (or a lossless versioned representation);
- audit and outbox identifiers;
- commit timestamp.

Processing order inside one transaction:

1. Resolve the scoped idempotency receipt.
2. If a receipt exists and fingerprint matches, return its original result without another mutation, audit record, or outbox event. This replay check occurs **before** expected-revision validation.
3. If a receipt exists and fingerprint differs, reject with `CartIdempotencyConflict`.
4. If no receipt exists, validate expected revision and command preconditions.
5. Apply the mutation, construct audit/outbox records, persist the receipt, and commit all records atomically.

The same key with a different operation is a different namespace only if the operation is part of the uniqueness key; adapters must not accidentally collide or replay across operations.

Receipts must be retained for at least the host's documented client retry horizon. Purging is permitted only after that horizon and after the cart lifecycle policy allows it. There is no universal fixed duration: hosts must configure and document it. If a receipt is purged, the host accepts that a very late retry may no longer be distinguishable from a new request.

## 5. Audit and outbox records

A successful state-changing command produces exactly one audit record and one outbox event in the same transaction as the new cart snapshot and idempotency receipt. Failed commands and exact replays produce neither.

Both records are immutable, versioned envelopes. Required common metadata:

- `schemaVersion` (positive integer);
- globally unique record/event ID;
- tenant and workspace IDs;
- cart aggregate ID and resulting revision;
- operation name;
- actor/principal ID from trusted execution scope;
- occurred-at UTC timestamp from the host clock;
- idempotency key and payload fingerprint;
- optional correlation and causation IDs.

The audit record additionally captures the command intent and a safe before/after summary sufficient for traceability. It must not copy unrelated Product/customer data or secrets.

The outbox event is a notification that the Cart aggregate changed. Its payload is a versioned Cart snapshot/projection or a clearly defined delta with enough metadata for consumers to detect gaps and reload state. Consumers must treat delivery as at-least-once and deduplicate by event ID; delivery is not part of the database transaction.

Audit and outbox data must be append-only to ordinary application operations. Corrections use compensating records, not mutation/deletion of historical records.

## 6. Atomicity and failure behavior

For each mutation, the following are one atomic commit unit:

1. new Cart snapshot/revision;
2. audit record;
3. outbox event;
4. idempotency receipt.

Any failure before commit leaves all four unchanged. A failure after commit but before the caller receives the response is recovered through exact idempotency replay.

Adapters must not publish directly to a broker inside the database transaction. A separate outbox dispatcher publishes committed events and records delivery state using the outbox subsystem's own contract.

## 7. Duplicate-line semantics

For add-line, duplicate matching is evaluated against the latest aggregate state **inside the same transaction**. The default identity tuple is:

`productId + nullable variantId + complete attributes map`

Map key insertion order is irrelevant. Quantity is not part of line identity. A matching line has its quantity increased by the requested quantity; otherwise a new line is created. If a domain use case needs distinct lines with the same tuple, it must introduce an explicit line discriminator rather than rely on race-prone client behavior.

Line ID allocation must happen only after idempotency replay has been ruled out and while the transaction has established the current state. The ID source must provide collision-resistant IDs. Unused IDs on replay are not an acceptable reason to weaken replay semantics.

## 8. Serialization and schema evolution

Persisted records use an explicit, versioned, deterministic representation. Do not rely on Dart runtime object serialization or unstable `toString()` output. Attribute maps are serialized with deterministic key ordering. Unknown future schema versions must be treated as unsupported/unknown, not silently decoded as empty state.

Adapters must define migration behavior for older supported schema versions and preserve audit/outbox history. Migrations must be transactional where the storage engine supports it, restart-safe, and tested against representative old fixtures.

## 9. Sembast adapter profile

A future `alhambra_commerce_cart_sembast` package may provide local/offline persistence. It must remain optional and depend on Cart application/domain contracts, not the reverse.

Sembast transaction support can provide an atomic local commit when all four records are stored in the same database transaction. It does **not** establish distributed or multi-process coordination guarantees. The adapter must document its supported execution model and must not claim server-grade concurrent-writer guarantees without evidence.

The adapter does not provide encryption by itself. Production hosts must supply and verify encryption at rest, key management, backup protection, and access controls before storing sensitive customer/cart data. Database lifecycle remains host-owned.

## 10. Required adapter contract tests

Every adapter must prove:

- tenant/workspace isolation for reads and writes;
- exact replay returns the original snapshot and emits no duplicate audit/outbox records;
- same key with different payload or operation is rejected;
- replay is resolved before expected-revision validation;
- competing commands against one revision cannot both commit as revision (n+1);
- duplicate-line matching is atomic and deterministic;
- mutation, audit, outbox, and receipt commit or roll back together;
- a simulated response loss after commit can be recovered by replay;
- serialization round trips preserve all Cart fields and attribute values;
- unsupported schema versions fail closed;
- restart/reopen behavior preserves committed data and receipts.

## 11. Current implementation gap

The current application transaction port passes audit/event IDs but does not yet define versioned audit/outbox payloads, timestamps, correlation metadata, or an in-transaction line-ID allocation contract. Its `newLineId` is currently generated before the adapter resolves idempotency. The next code change must close these gaps before a concrete adapter is called production-ready.

This document is the acceptance contract for M4/M5. It does not claim that these guarantees are already implemented.
