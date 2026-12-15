# Supply Chain Inventory lot lifecycle and quality release — M26

## Scope

M26 implements the first trusted lifecycle transition slice using the existing
`InventoryLotStatusChangeCommand`. It does not create a second lot model,
status enum, stock ledger or database abstraction.

The application service delegates identity and policy to host-provided
authorization and delegates atomic persistence to the shared Inventory
transaction adapter. The SQLite lifecycle adapter reuses the receiving
adapter's schema initialization and the existing `alhambra_data.Database`
transaction boundary.

## Supported transitions

- `received -> quarantined`
- `received -> released` (requires quality evidence)
- `received -> recalled` (requires recall case reference)
- `quarantined -> released` (requires quality evidence)
- `quarantined -> recalled` (requires recall case reference)
- `released -> quarantined`
- `released -> recalled` (requires recall case reference)

All transitions require a non-empty reason code, host authorization and the
expected lot revision. A hard-expired lot cannot be quality released at the
command's occurred-at instant. Recalled lots are terminal in this slice and
are excluded from future reservations by the existing released-only allocation
predicate. Existing reservations and lot balances are not silently rewritten.

## Atomicity and replay

The SQLite adapter scopes the lot lookup by trusted tenant/workspace and
warehouse membership. It checks scoped idempotency before revision validation
so an identical replay returns the committed current lot snapshot. A changed
payload under the same key conflicts. The status update, revision increment,
idempotency row, audit row and outbox event share one transaction.

## Deliberate non-goals

- No physical stock adjustment, consumption, waste, disposal or depletion.
  These require Inventory movement/disposition commands that reconcile exact
  quantities; status-only shortcuts would corrupt on-hand balances.
- No quality workflow engine, laboratory integration, document storage or
  evidence verification. The host authorization/policy adapter must verify
  the referenced evidence before permitting release.
- No recall notification dispatcher; the adapter persists an outbox event only.
- No F&B-owned lot status or parallel inventory ledger.
- No claim that local SQLite is a global multi-device stock authority.

## Validation

Domain and application tests cover typed command and host authorization
requirements. SQLite tests cover quality release, expiry rejection, legal
transition enforcement, revision conflicts, replay, tenant isolation and
transaction rollback on outbox failure.
