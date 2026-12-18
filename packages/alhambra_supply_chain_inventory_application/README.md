# Supply Chain Inventory application

Host-composed application services for Inventory receiving, reservations and
lot lifecycle changes. This package coordinates trusted execution scope, host
authorization, typed commands, deterministic versioned idempotency fingerprints
and transaction ports. It contains no database or Flutter implementation.

The host must resolve `InventoryExecutionScope` from authenticated identity
and membership. Its constructor is not a security boundary; only trusted
composition code should create or pass it. Each receive/reserve/release/lifecycle
action is authorized by the host-provided authorization port.

Use `InventoryReservationService` for FEFO reservation and full release of an
active reservation. Use `InventoryLotLifecycleService` for revision-checked
status changes. Quality release requires an evidence reference, and recall
requires a traceable case reference. The host authorization/policy adapter must
verify those references; a non-empty string alone is not evidence verification.

Partial consumption, partial release, reservation expiry and physical
disposition are not implemented.

## Stock movements

Use `InventoryStockMovementService` for unreserved issue, waste, disposal and
positive/negative adjustments. Each command requires a revision, exact
coefficient/scale quantity, reason and source reference. The host authorizes
each operation. Reserved-stock fulfillment is deliberately separate and needs
an allocation-aware command that reconciles reservation allocations and lot
balances atomically.
