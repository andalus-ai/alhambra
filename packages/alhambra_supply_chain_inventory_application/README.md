# Supply Chain Inventory application

Host-composed application service for the first receiving use case. This
package coordinates trusted execution scope, host authorization, typed
Inventory commands, deterministic idempotency fingerprinting and a receiving
transaction port. It contains no database or Flutter implementation.

The host must resolve `InventoryExecutionScope` from authenticated identity
and membership. Its constructor is not a security boundary; only trusted
composition code should create or pass it. Authorization is evaluated for
the product and warehouse on each receive request.

The service does not implement stock persistence. Use
`alhambra_supply_chain_inventory_sqlite` with a host-selected
`alhambra_data.Database` adapter, or a future server persistence adapter.
