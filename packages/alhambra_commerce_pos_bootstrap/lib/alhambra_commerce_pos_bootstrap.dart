/// Host-owned bootstrap and recovery contracts for POS encrypted storage.
///
/// This package contains no database, Flutter, cryptography or key-generation
/// implementation. A concrete host backend must enforce the atomicity and
/// durability guarantees documented by these contracts.
library alhambra_commerce_pos_bootstrap;

export 'src/pos_outbox_bootstrap.dart';
export 'src/pos_outbox_bootstrap_evidence.dart';
export 'src/pos_outbox_bootstrap_evidence_source.dart';
