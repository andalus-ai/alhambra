/// Pure Dart Supply Chain Inventory domain contracts.
///
/// This package owns stable, framework-independent Inventory lot read models
/// and ports. Persistence, authorization, transactions and stock mutation are
/// provided by the trusted host and owning Inventory service.
library alhambra_supply_chain_inventory_domain;

export 'src/models/inventory_quantity.dart';
export 'src/models/inventory_lot_status.dart';
export 'src/models/inventory_lot_snapshot.dart';
export 'src/queries/inventory_lot_query.dart';
export 'src/ports/inventory_lot_read_port.dart';
