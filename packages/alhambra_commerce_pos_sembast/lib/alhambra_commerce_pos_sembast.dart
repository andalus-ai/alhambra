/// Optional Sembast persistence adapter for the POS order-save outbox.
///
/// This package does not open or close the database, choose a file path,
/// provision encryption keys, encrypt database contents, or perform backup
/// and restore. Those responsibilities remain with the host application.
library alhambra_commerce_pos_sembast;

export 'src/sembast_pos_order_save_outbox_snapshot_store.dart';
