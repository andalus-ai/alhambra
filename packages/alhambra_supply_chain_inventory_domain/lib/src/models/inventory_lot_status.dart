/// Canonical operational states exposed by the Inventory lot read contract.
///
/// This enum describes status vocabulary only; legal transitions and
/// authorization are enforced by the owning Inventory service.
enum InventoryLotStatus {
  received,
  quarantined,
  released,
  recalled,
  depleted,
  disposed,
}
