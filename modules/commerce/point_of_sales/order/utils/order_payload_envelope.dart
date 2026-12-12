import 'package:alhambra_commerce_pos_domain/alhambra_commerce_pos_domain.dart';

import '../models/order.dart';
import 'order_payload_mapper.dart';

export 'package:alhambra_commerce_pos_domain/alhambra_commerce_pos_domain.dart';

const defaultPOSOrderPayloadSource = 'kaysir_ui.point_of_sales';

extension POSOrderPayloadEnvelopeMapper on Order {
  POSOrderPayloadEnvelope toPOSPayloadEnvelope({
    DateTime? preparedAt,
    String source = defaultPOSOrderPayloadSource,
  }) {
    return buildPOSOrderPayloadEnvelope(
      this,
      preparedAt: preparedAt,
      source: source,
    );
  }
}

/// Application adapter that maps the legacy POS Order into the stable,
/// host-neutral payload contract.
POSOrderPayloadEnvelope buildPOSOrderPayloadEnvelope(
  Order order, {
  DateTime? preparedAt,
  String source = defaultPOSOrderPayloadSource,
}) {
  return POSOrderPayloadEnvelope(
    schemaVersion: posOrderPayloadSchemaVersion,
    idempotencyKey: posOrderPayloadIdempotencyKey(order),
    source: source,
    preparedAt: preparedAt ?? DateTime.now(),
    payload: order.toPOSPayload(),
  );
}

/// Preserves the existing idempotency-key derivation for queued sales.
String posOrderPayloadIdempotencyKey(Order order) {
  return [
    'pos-order',
    order.id.trim(),
    order.status.trim(),
    order.createdAt.toUtc().toIso8601String(),
  ].join(':');
}
