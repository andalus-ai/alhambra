# Supply Chain Inventory receiving transaction — M23

## Delivered scope

M23 introduces two package boundaries:

- `alhambra_supply_chain_inventory_application`: host-composed receiving
  service, trusted execution scope, authorization port, transaction port,
  ID generator and versioned canonical request fingerprint.
- `alhambra_supply_chain_inventory_sqlite`: first concrete receiving adapter
  over the shared `alhambra_data.Database` contract.

The adapter's transaction persists receipt, lot, idempotency outcome, audit
and outbox event atomically. It returns the existing lot for an identical
replay and rejects a reused key with a changed fingerprint. It also rejects
duplicate receipt IDs and duplicate supplier/reference pairs within the
trusted tenant/workspace partition.

## Security boundary

The host must authenticate the caller, resolve tenant/workspace/principal and
warehouse membership, construct the execution scope and inject authorization.
The scope constructor is not a language-enforced security primitive; the
application package explicitly relies on trusted dependency injection and
composition. The adapter scopes every query/write by the resolved
tenant/workspace key and does not accept scope values from the receipt command.

## Transaction model

All five durable effects use one `Database.transaction` callback. The
transaction adapter is responsible for rollback. The package does not open
connections or select FFI versus sqflite; the host supplies the selected
adapter. The outbox is persisted but not dispatched in this milestone.

## Deliberate limits

- Existing command source identity is supplier + supplier reference only;
  typed source kind and source-line identity are not represented yet.
- No reservation, lifecycle transition, stock movement or consumption API.
- No outbox worker, lease/retry loop or exactly-once guarantee.
- No claim of server-grade multi-device consistency or physical-device test
  evidence from the package implementation itself.
- No encryption-at-rest or backup policy; those remain host responsibilities.

## Verification required

Run each package's `dart format`, `dart analyze` and `dart test`. The
SQLite adapter must be tested using file-backed independent connections,
restart/reopen, transaction rollback injection, identical replay,
same-key/different-payload conflict, duplicate source conflict and scope
isolation. Also run the existing `alhambra_data_sqflite` native integration
workflow separately; FFI success does not imply Android/iOS success.
