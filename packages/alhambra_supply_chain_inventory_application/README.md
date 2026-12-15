# Supply Chain Inventory application

Host-composed application services for Inventory receiving and reservations.
This package coordinates trusted execution scope, host authorization, typed
commands, deterministic versioned idempotency fingerprints and transaction
ports. It contains no database or Flutter implementation.

The host must resolve `InventoryExecutionScope` from authenticated identity
and membership. Its constructor is not a security boundary; only trusted
composition code should create or pass it. Each receive/reserve/release action
is authorized by the host-provided authorization port.

Use `InventoryReservationService` for FEFO reservation and full release of
an active reservation. It delegates atomic persistence to
`InventoryReservationTransactionPort`. Partial consumption, partial release,
and reservation expiry are not implemented in M25.
