# Commerce Cart Application Rules

- Orchestrate Cart only; do not own Product, pricing/Money, tax, promotions,
  Inventory, Checkout, Payment, Order or Fulfillment.
- Trusted host composition supplies execution scope and authorization.
- Authorize every operation before transaction execution.
- Use versioned canonical fingerprints over normalized typed fields.
- The transaction adapter atomically enforces revision/idempotency, mutation,
  audit and outbox. Identical key/payload retries return the original result;
  reusing a key with another payload is rejected.
- Add-line matching is exact Product ID, nullable variant ID and full
  key/value attribute equality, independent of map insertion order.
- Generate distinct line, audit and event IDs; persist none on rejected writes.
- Never accept tenant, workspace, principal or authorization scope from UI DTOs.
