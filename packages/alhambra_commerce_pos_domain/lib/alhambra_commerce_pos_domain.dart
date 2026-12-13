/// Pure Dart contracts for independently composable POS capabilities.
///
/// Owns stable POS payload and offline outbox domain types. Persistence,
/// encryption, transport, framework integration and host composition remain
/// outside this package.
library alhambra_commerce_pos_domain;

export 'src/order/pos_order_payload_envelope.dart';
export 'src/errors/pos_order_save_error_message_policy.dart';
export 'src/outbox/pos_order_save_outbox.dart';
export 'src/outbox/pos_order_save_outbox_activity.dart';
export 'src/outbox/pos_order_save_outbox_codec.dart';
