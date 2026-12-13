import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../../modules/commerce/point_of_sales/order/utils/order_save_outbox.dart';
import '../../../modules/commerce/point_of_sales/order/utils/order_save_outbox_activity.dart';
import '../../../modules/commerce/point_of_sales/order/utils/order_save_outbox_codec.dart';

void main() {
  final fixtureFile = File(
    '../packages/alhambra_commerce_pos_domain/test/fixtures/pos_order_save_outbox_v1.json',
  );

  group('POS order outbox v1 persisted compatibility', () {
    test('decodes the captured legacy snapshot without changing its contract', () {
      final fixture = jsonDecode(fixtureFile.readAsStringSync()) as Map<String, dynamic>;
      final codec = const POSOrderSaveOutboxCodec();

      final restored = codec.decode(Map<String, Object?>.from(fixture));

      expect(posOrderSaveOutboxSchemaVersion, 'kaysir.pos.order_outbox.v1');
      expect(restored.entries, hasLength(2));
      expect(restored.entries.map((entry) => entry.status), [
        POSOrderSaveOutboxStatus.pending,
        POSOrderSaveOutboxStatus.pending,
      ], reason: 'in-flight sending entries recover as pending by default');
      expect(restored.entries.map((entry) => entry.attempts), [2, 1]);
      expect(restored.entries.first.idempotencyKey,
          'pos-order:order-100:open:2026-12-12T09:00:00.000Z');
      expect(restored.activity, hasLength(4));
      expect(restored.activity.last.type, POSOrderSaveOutboxActivityType.clearedSent);
      expect(restored.activity.last.count, 3);
    });

    test('round-trips the canonical fixture when in-flight recovery is disabled', () {
      final fixture = jsonDecode(fixtureFile.readAsStringSync()) as Map<String, dynamic>;
      final codec = const POSOrderSaveOutboxCodec();
      final restored = codec.decode(
        Map<String, Object?>.from(fixture),
        resetInFlight: false,
      );

      expect(codec.encode(
        restored,
        encodedAt: DateTime.parse('2026-12-12T10:00:00.000Z'),
      ), fixture);
    });

    test('rejects inconsistent entry counts rather than silently truncating data', () {
      final fixture = jsonDecode(fixtureFile.readAsStringSync()) as Map<String, dynamic>;
      fixture['entryCount'] = 99;

      expect(
        () => const POSOrderSaveOutboxCodec().decode(Map<String, Object?>.from(fixture)),
        throwsFormatException,
      );
    });

    test('preserves the idempotent enqueue contract and bounded activity history', () {
      final fixture = jsonDecode(fixtureFile.readAsStringSync()) as Map<String, dynamic>;
      final outbox = const POSOrderSaveOutboxCodec().decode(
        Map<String, Object?>.from(fixture),
        resetInFlight: false,
      );
      final duplicate = outbox.enqueue(outbox.entries.first.envelope);

      expect(identical(duplicate, outbox), isTrue);
      expect(outbox.activity, hasLength(4));
      expect(POSOrderSaveOutbox.activityLimit, 50);
    });
  });
}
