# Commerce POS Sembast bootstrap journal M33

## Scope

M33 adds `SembastPOSOutboxBootstrapJournalStore` to the existing optional
`alhambra_commerce_pos_sembast` adapter. It implements the journal port from
`alhambra_commerce_pos_bootstrap` using one Sembast database transaction for
each compare-and-set update.

This reuses the existing optional Sembast dependency and host-owned Database
handle. It does not add a new database engine or activate the adapter in the
standalone host runtime.

## Implemented guarantees

- A journal is keyed by the exact tenant/store scope pair.
- Initial creation requires expected revision `-1`, persists revision `0`,
  and permits only the `reservedNew` state.
- Each update requires the exact current revision and next revision
  `expectedRevision + 1`.
- Sembast reads the current record and writes the next record in one database
  transaction.
- Concurrent writers using the same revision are serialized by the
  transaction; only one may commit.
- Store UUID, intent ID and scope are immutable after journal creation.
- State changes must follow the lifecycle transition policy.
- Once a key reference is attached, it cannot be silently replaced.
- Unknown schema/state or malformed records fail closed; they are not reset
  or overwritten as an empty journal.
- File-backed reopen tests verify the journal record remains readable after
  closing and reopening the database.

## Explicit limits

This is a journal-store adapter, not a full
`POSOutboxBootstrapBackend`. It does not implement authoritative
`inspectAndReserveNewStore`, issue/consume one-use authorization, inspect
legacy LocalDB data, inspect external manifests or backup provenance, or
create keys.

The transaction guarantee is scoped to operations using the same Sembast
Database transaction domain. No cross-process lock, multi-process exclusion,
mobile process-kill durability, encrypted storage, backup/restore consistency,
or filesystem atomicity is claimed. The caller owns database opening, path,
lifecycle, platform setup and protection.

The Sembast POS outbox snapshot adapter remains plaintext and is not approved
for production sales/customer data. This journal adapter does not change that.

## Validation requirements still open

Before this adapter can support production bootstrap, add a concrete host
coordinator and authoritative evidence inventory that can distinguish a truly
new store from an existing empty database, legacy data, restored backup,
external manifest, permission failure and unknown state. Implement a
host-only single-use authorization issuer/consumer and test replay, expiry,
wrong scope/store/intent and simultaneous consumption.

Run the package tests, formatter, analyzer and dependency resolution with the
supported Dart SDK. Then run Android/iOS integration, process-kill recovery,
backup/restore and physical-device tests. No such results are implied by M33.
