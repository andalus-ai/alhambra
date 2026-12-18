# alhambra_commerce_pos_sembast

Optional Sembast implementation of the POS outbox snapshot-store port.

This package is intentionally not a default dependency of the Alhambra host.
It accepts a database handle opened and owned by the host:

- The host selects an application-private database path.
- The host opens, shares and closes the Sembast database handle.
- The host supplies encryption and backup/restore policy.
- The host injects this adapter through
  `posOrderSaveOutboxSnapshotStoreProvider`.

The adapter writes one JSON-compatible snapshot to one record in a Sembast
transaction. It does not encrypt data. Do not use it for production sales or
customer data until a separately reviewed encryption implementation and
Android/iOS integration validation are complete.

See [M25 adapter spike](../../../Docs/COMMERCE_POS_SEMBAST_SNAPSHOT_ADAPTER_M25.md)
for behavior, test scope and remaining production gates.
