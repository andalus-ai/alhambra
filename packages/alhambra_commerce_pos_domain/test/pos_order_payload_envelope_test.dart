import 'package:alhambra_commerce_pos_domain/alhambra_commerce_pos_domain.dart';
import 'package:test/test.dart';

void main() {
  group('FallbackPOSOrderSaveErrorMessagePolicy', () {
    const policy = FallbackPOSOrderSaveErrorMessagePolicy();

    test('returns the caller fallback without exposing raw exceptions', () {
      expect(
        policy.messageFor(
          StateError('database password leaked'),
          fallbackMessage: 'Order remains queued.',
        ),
        'Order remains queued.',
      );
    });

    test('returns an empty fallback unchanged', () {
      expect(policy.messageFor('error', fallbackMessage: ''), isEmpty);
    });
  });

  group('POSOrderPayloadEnvelope', () {
    test('round-trips the existing persisted payload schema', () {
      final envelope = POSOrderPayloadEnvelope(
        schemaVersion: posOrderPayloadSchemaVersion,
        idempotencyKey: 'pos-order:order-1:open:2026-12-12T00:00:00.000Z',
        source: 'kaysir_ui.point_of_sales',
        preparedAt: DateTime.utc(2026, 12, 12),
        payload: const {
          'id': 'order-1',
          'items': [
            {'productId': 'product-1', 'quantity': 2},
          ],
        },
      );

      final restored = POSOrderPayloadEnvelope.fromJson(envelope.toJson());

      expect(restored.schemaVersion, 'kaysir.pos.order.v1');
      expect(restored.idempotencyKey, envelope.idempotencyKey);
      expect(restored.source, envelope.source);
      expect(restored.preparedAt, envelope.preparedAt);
      expect(restored.payload, envelope.payload);
    });

    test('rejects missing required envelope fields', () {
      expect(
        () => POSOrderPayloadEnvelope.fromJson(const {
          'schemaVersion': posOrderPayloadSchemaVersion,
          'idempotencyKey': 'key-1',
          'source': 'pos',
        }),
        throwsFormatException,
      );
    });

    test('rejects payload maps with non-string keys', () {
      expect(
        () => POSOrderPayloadEnvelope.fromJson({
          'schemaVersion': posOrderPayloadSchemaVersion,
          'idempotencyKey': 'key-1',
          'source': 'pos',
          'preparedAt': '2026-12-12T00:00:00.000Z',
          'payload': {1: 'invalid'},
        }),
        throwsFormatException,
      );
    });

    test('freezes decoded nested maps and lists', () {
      final envelope = POSOrderPayloadEnvelope.fromJson({
        'schemaVersion': posOrderPayloadSchemaVersion,
        'idempotencyKey': 'key-1',
        'source': 'pos',
        'preparedAt': '2026-12-12T00:00:00.000Z',
        'payload': {
          'items': [
            {'productId': 'product-1'},
          ],
        },
      });

      expect(
        () => (envelope.payload['items'] as List<Object?>).add('mutated'),
        throwsUnsupportedError,
      );
      expect(
        () =>
            ((envelope.payload['items'] as List<Object?>).first
                    as Map<String, Object?>)['productId'] =
                'mutated',
        throwsUnsupportedError,
      );
    });
  });
}
