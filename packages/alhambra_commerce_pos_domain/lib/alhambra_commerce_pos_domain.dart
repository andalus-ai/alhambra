/// Pure Dart domain contracts for independently composable POS capabilities.
///
/// This package owns stable POS payload value objects and schema identifiers.
/// It deliberately has no dependency on Flutter, routing, Kaysir services,
/// database engines, Alhambra plugin runtime or host application models.
library alhambra_commerce_pos_domain;

export 'src/order/pos_order_payload_envelope.dart';
