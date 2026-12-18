# Supply Chain Inventory application contracts — M22

## Status and scope

M22 closes the application-boundary contract gaps identified by M19–M21. It is an architecture decision and implementation gate, not a claim that durable Inventory persistence exists. The current domain package remains pure Dart and defines business commands, snapshots and ports. The host remains responsible for trusted identity, authorization and composition. The future Inventory application service coordinates those pieces; a concrete storage adapter provides atomic persistence.

This milestone intentionally does not add a database schema, repository abstraction, generic unit-of-work framework, transport DTOs, local-stock synchronization protocol or a second identity/outbox implementation.

## Ownership and dependency direction

```text
Host / composition root
  ├─ authenticates request and resolves trusted execution scope
  ├─ supplies authorization policy and clock / ID facilities
  └─ invokes Inventory application service
          ├─ validates business command and policy
          ├─ coordinates domain ports
          └─ invokes persistence transaction boundary
                  ├─ Inventory lot / receipt / reservation state
                  ├─ idempotency outcome
                  ├─ audit record
                  └─ outbox event
```

- **Identity/security** owns authentication, principal identity, membership and permission evaluation. Inventory must consume those capabilities rather than implement its own ACL or tenant membership model.
- **Host** resolves tenant, workspace, warehouse and actor scope from authenticated session plus trusted server-side policy. IDs supplied in a command are resource references, never proof of authority.
- **Supply Chain Inventory** owns receipt, lot, stock, reservation and food-safety lifecycle invariants.
- **Persistence adapter** owns the physical transaction, constraints, locking/conditional updates and durable records. It must use the shared `alhambra_data.Database` contract and a selected supported adapter rather than inventing a parallel database API.
- **Outbox delivery** uses the existing Alhambra outbox patterns where compatible. Do not introduce a second generic dispatcher just for Inventory.

The domain package must not depend on the host, identity/security implementation, Flutter, Riverpod, database packages or plugin runtime.

## Trusted execution scope and authorization

The application boundary must receive a host-resolved execution context. Conceptually it contains:

- tenant and workspace identity;
- authenticated principal / service actor;
- authorized warehouse scope (one or more explicit warehouse IDs);
- correlation and causation identifiers;
- request timestamp supplied by a trusted clock, not a client timestamp used as an authorization signal.

The context is a trusted capability passed by the composition root, not reconstructed from command fields. Do not expose a public factory that lets arbitrary callers manufacture an authorized context from strings. Prefer an interface/opaque host-owned value or resolver result whose construction is controlled by the host package.

The application service must authorize the specific action and resource scope before mutation and fail closed if identity, membership, warehouse access or policy evaluation is unavailable. Re-check authorization at the appropriate boundary for long-running or queued work; do not persist a transient permission decision as permanent authority.

Commands may retain `warehouseId`, `productId`, `lotId` and similar business references. The service must verify that each reference belongs to the trusted scope and that the actor can perform the requested operation. A caller-supplied tenant ID, principal ID, role, permission list or “authorized” boolean must never be accepted as proof.

## Idempotency contract

Every mutating command is scoped by trusted tenant/workspace and operation type. The idempotency record must include:

- stable key (bounded length and validated);
- operation name and contract version;
- canonical payload fingerprint and fingerprint algorithm/version;
- terminal outcome reference or serialized outcome sufficient to reproduce the original result;
- creation/expiry metadata according to an explicit retention policy.

Required behavior:

1. First use claims the scoped key and commits its outcome with the domain mutation.
2. Same key + same canonical payload returns the original committed outcome; it must not repeat side effects.
3. Same key + different canonical payload returns a typed idempotency conflict. It must not overwrite the first request or leak the original payload.
4. Concurrent first-use requests for the same scoped key result in exactly one committed operation; the losing request reads the committed outcome or receives a retryable conflict according to the adapter contract.
5. Failed transactions leave neither a successful idempotency outcome nor partial stock/audit/outbox effects.

Fingerprint canonicalization must be explicit and versioned. Hash normalized typed fields, not arbitrary JSON map serialization. Normalize timestamps to a defined UTC representation; preserve integer coefficient, decimal scale and unit code; distinguish absent optional values from explicit values where domain semantics differ. Do not silently normalize business identifiers beyond the domain's declared rules. Use a vetted cryptographic hash implementation supplied by an existing dependency; do not implement cryptography locally.

Receipt source identity is a separate business uniqueness rule, not a replacement for idempotency. A receipt may have an optional external source (supplier delivery note, purchase order, transfer, production batch, or manual receipt). When a source is present, uniqueness is scoped by tenant/workspace + source type + source ID + source line ID, with the owning workflow defining whether line identity is mandatory. Manual receipts without an external source remain valid and are protected by idempotency plus the receipt's own stable ID. A duplicate source identity with a different payload is a business conflict, not an idempotent replay.

## Atomic mutation, audit and outbox

A successful state-changing operation must commit all of the following in one database transaction:

- lot / receipt / reservation state changes;
- idempotency claim and replayable outcome;
- immutable audit record;
- outbox event(s).

No caller may observe a success result before that transaction commits. Rollback must leave none of those effects visible. Do not write audit or publish an event after the transaction as a best-effort side effect.

### Audit record contract

An Inventory audit record is immutable and records at least:

- stable audit ID;
- trusted tenant/workspace and actor/service identity;
- action code and target resource type/ID;
- prior and resulting aggregate revision where applicable;
- trusted occurrence timestamp;
- correlation/causation identifiers;
- typed, allow-listed metadata needed to explain the action.

Do not copy secrets, credentials, unrestricted request bodies or unnecessary personal data into audit metadata. Distinguish the event's business occurrence time (e.g. goods physically received) from the trusted time the system accepted and recorded the operation.

### Outbox envelope contract

An Inventory outbox event must carry:

- stable globally unique event ID;
- trusted tenant/workspace scope;
- aggregate type, aggregate ID and resulting aggregate revision;
- event type and schema version;
- trusted occurrence/recorded timestamps;
- correlation/causation identifiers;
- a versioned, typed payload envelope.

Delivery is at-least-once. Consumers deduplicate by event ID and must tolerate retries and reordering; aggregate revision is available for ordering/gap detection. The transaction stores the event; a separate dispatcher publishes it. Acknowledgement/retry state is managed using the established lease-token pattern so a stale worker cannot acknowledge another worker's lease. Do not claim exactly-once delivery.

## Reservation consistency and quantity rules

The application service treats client-side FEFO proposals and previously read snapshots as advisory only. The transaction must:

1. re-read eligible lots within trusted tenant/workspace/warehouse and product scope;
2. enforce lifecycle, quarantine/recall and expiry policy at the mutation's trusted evaluation time;
3. calculate availability using exact coefficient/scale and unit identity;
4. allocate the complete requested quantity or fail without partial reservation;
5. conditionally update each affected lot/reservation against the version observed in the transaction;
6. persist all allocations and the new aggregate revisions atomically.

Two concurrent reservations must never allocate the same available units. The adapter must demonstrate this with competing independent connections, not only concurrent calls sharing one connection. On SQLite, use the adapter's supported transaction/locking semantics and retry bounded busy/serialization failures; do not imply SQLite provides server-grade multi-device coordination. For a shared multi-device or multi-site stock authority, the server-side Inventory service is authoritative. Local SQLite may support offline workflows only with an explicit later reconciliation/conflict policy; it cannot independently guarantee global availability.

Quantity equality requires matching unit and compatible decimal scale. No binary floating-point arithmetic, implicit unit conversion, rounding-to-fit, or silent scale coercion is allowed. Unit conversion must be explicit, versioned and owned by product/Inventory policy.

## Lot lifecycle and evidence policy

The status enum is vocabulary, not a complete state machine. The owning Inventory policy must define an explicit transition matrix and enforce it in the application/domain service. At minimum:

- received stock may become available only after required receiving/quality checks;
- quarantine blocks reservation and consumption;
- recall blocks new allocation and triggers the defined containment workflow;
- expired stock cannot be newly reserved or consumed;
- release from quarantine requires an authorized disposition and recorded evidence;
- terminal/disposed stock cannot be silently restored to available;
- every transition checks expected revision and records actor, reason and evidence/source references where required.

Evidence requirements vary by transition. Do not make one generic free-text reason satisfy every food-safety or regulatory requirement. Keep evidence references typed and validate access/retention through the owning document/evidence capability.

## M23 implementation gate

The first implementation slice should be receiving only, using the shared database contract and one concrete adapter at a time:

1. define the minimal typed receipt/source identity and audit/outbox payloads;
2. resolve trusted execution context and authorize warehouse/product access through host-owned ports;
3. atomically persist receipt, lot, idempotency outcome, audit and outbox;
4. test identical replay, changed-payload conflict, source-identity conflict, rollback, restart durability and two-connection competing receipt;
5. run package format/analyze/tests and adapter tests; run native Android/iOS integration separately for the sqflite adapter when available.

Reservation persistence and lifecycle transition execution remain subsequent slices. Do not bundle them into the first receipt adapter before their concurrency and evidence policies have executable tests.

## Explicit non-goals

- No authorization data inside caller-controlled command DTOs.
- No second identity, permission, audit, outbox dispatcher or transaction framework.
- No second stock ledger in Commerce or F&B.
- No local SQLite claim of global stock consistency.
- No exactly-once messaging claim.
- No persistence schema or production-ready adapter claim in M22.

## Acceptance checklist

- [ ] Host-owned trusted scope cannot be forged from request DTO fields.
- [ ] Authorization is evaluated for the requested action and resource scope.
- [ ] Idempotency key scope, canonical fingerprint and conflict behavior are versioned.
- [ ] Receipt source uniqueness is distinct from request idempotency.
- [ ] State, idempotency, audit and outbox share one transaction.
- [ ] Outbox delivery is documented as at-least-once with consumer deduplication.
- [ ] Reservation revalidation uses exact quantities and adapter-backed concurrency controls.
- [ ] Lifecycle transitions have explicit policy and evidence requirements.
- [ ] M23 tests cover rollback, replay, conflicts, restart and independent connections.
