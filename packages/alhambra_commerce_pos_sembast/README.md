# alhambra_commerce_pos_sembast

Optional Sembast implementation of the POS outbox snapshot-store port.

This package is intentionally not a default dependency of the Alhambra host.
It accepts a database handle opened and owned by the host:

- The host selects an application-private database path.
- The host opens, shares and closes the Sembast database handle.
- The host supplies encryption and backup/restore policy.
- The host injects this adapter through
  `posOrderSaveOutboxSnapshotStoreProvider`.

The adapter writes one JSON-compatible snapshot to one Sembast record in a
transaction. Its presence inspection reports:

- `Absent` only after a successful lookup returns no record;
- `Present` for every readable map, including an empty map;
- `Unknown` for read errors and records that cannot be read as a map.

An `Unknown` result must never be converted into absence or used to authorize
new-store bootstrap. `inspectOutboxRecordsEvidence()` maps this exact result
into the shared M34 `outboxRecords` evidence category without creating a
parallel evidence vocabulary. This covers only the outbox snapshot record; it
does not establish whole-store absence or atomicity across bootstrap evidence
sources. The host must still inspect every other required category and may set
`inspectionWasAtomic` only after independently verifying one shared lock or
serializable transaction boundary.

The adapter does not encrypt data. Do not use it for production sales or
customer data until a separately reviewed encryption implementation and
Android/iOS integration validation are complete.

See [M25 adapter spike](../../../Docs/COMMERCE_POS_SEMBAST_SNAPSHOT_ADAPTER_M25.md)
and [M38 presence-aware adapter](../../Docs/architecture/commerce/COMMERCE_POS_SEMBAST_PRESENCE_ADAPTER_M38.md)
for behavior, test scope and remaining production gates.
