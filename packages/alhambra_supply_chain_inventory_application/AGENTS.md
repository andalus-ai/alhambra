# Supply Chain Inventory Application Rules

- Application services orchestrate; they do not own identity, persistence or
  outbox delivery.
- Only trusted host composition may construct and pass execution scope.
- Authorize every operation and concrete product/warehouse or reservation.
- Canonical fingerprints must be versioned and derive from typed normalized
  fields, never arbitrary JSON serialization or floating-point values.
- Generate distinct stable IDs for reservation, audit and outbox records.
- Keep the transaction port atomic; never report success before commit.
- Reservation allocation policy is FEFO; eligibility and exact availability
  must be revalidated by the persistence adapter inside the transaction.
- Lifecycle changes require host authorization, a reason code and an expected
  lot revision. Quality release requires a traceable evidence reference;
  recall requires a traceable recall-case reference.
- Do not implement disposal/depletion as a status-only shortcut: those
  operations must reconcile physical quantity through Inventory movements.
- Do not put authorization claims or trusted tenant IDs into client commands.


- Stock movement authorization is host-owned. Every movement has an expected
  lot revision, exact quantity, reason and source reference.
- Physical issues, waste, disposal and adjustments must update the canonical
  lot balance and append movement, audit and outbox records atomically.
- Never change stock through legacy Commerce callbacks or by mutating a read
  model. Do not model reserved-stock fulfillment as an unreserved issue.

- Reservation fulfillment is allocation-aware, never an unreserved issue.
- Authorize each fulfillment against trusted scope; fingerprint typed exact quantities.
- The transaction adapter must consume only original remaining allocations and atomically reconcile lot on-hand, reserved balance, issue movement, idempotency, audit and outbox.
- Partial fulfillment preserves the remaining reserved quantity; over-fulfillment is a conflict.
