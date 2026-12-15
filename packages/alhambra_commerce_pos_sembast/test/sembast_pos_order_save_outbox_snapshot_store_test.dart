import 'dart:convert';
import 'dart:io';

import 'package:alhambra_commerce_pos_domain/alhambra_commerce_pos_domain.dart';
import 'package:alhambra_commerce_pos_sembast/alhambra_commerce_pos_sembast.dart';
import 'package:sembast/sembast.dart' show Database;
import 'package:sembast/sembast_io.dart' show databaseFactoryIo;
import 'package:test/test.dart';

void main() {
  group('SembastPOSOrderSaveOutboxSnapshotStore', () {
    late Directory directory;
    late Database database;
    late SembastPOSOrderSaveOutboxSnapshotStore store;

    setUp(() async {
      directory = await Directory.systemTemp.createTemp('alhambra-pos-outbox-');
      database = await databaseFactoryIo.openDatabase(
        '${directory.path}/pos_outbox.db',
      );
      store = SembastPOSOrderSaveOutboxSnapshotStore(database);
    });

    tearDown(() async {
      await database.close();
      await directory.delete(recursive: true);
    });

    test('reads and writes a complete snapshot', () async {
      final snapshot = <String, Object?>{
        'schemaId': 'kaysir.pos.order_outbox.v1',
        'schemaVersion': 1,
        'entryCount': 1,
        'entries': [
          {
            'id': 'entry-1',
            'idempotencyKey': 'pos-order:order-1:open:2026-12-15T00:00:00.000Z',
            'status': 'pending',
            'attempts': 2,
          },
        ],
      };

      await store.write(snapshot);

      expect(await store.read(), snapshot);
    });

    test('snapshot survives closing and reopening the file database', () async {
      const snapshot = <String, Object?>{
        'schemaId': 'kaysir.pos.order_outbox.v1',
        'schemaVersion': 1,
        'entryCount': 0,
        'entries': <Object?>[],
        'activity': <Object?>[],
      };

      await store.write(snapshot);
      await database.close();
      database = await databaseFactoryIo.openDatabase(
        '${directory.path}/pos_outbox.db',
      );
      store = SembastPOSOrderSaveOutboxSnapshotStore(database);

      expect(await store.read(), snapshot);
    });

    test('failed JSON encoding preserves the last committed snapshot', () async {
      const committed = <String, Object?>{
        'schemaId': 'kaysir.pos.order_outbox.v1',
        'schemaVersion': 1,
        'entryCount': 0,
        'entries': <Object?>[],
      };
      await store.write(committed);

      await expectLater(
        store.write(<String, Object?>{'unsupported': Object()}),
        throwsA(isA<JsonUnsupportedObjectError>()),
      );

      expect(await store.read(), committed);
    });

    test('overlapping writes complete without a partial snapshot', () async {
      const first = <String, Object?>{'revision': 1, 'entries': <Object?>[]};
      const second = <String, Object?>{'revision': 2, 'entries': <Object?>[]};
      const final = <String, Object?>{'revision': 3, 'entries': <Object?>[]};

      await Future.wait([store.write(first), store.write(second)]);
      await store.write(final);

      expect(await store.read(), final);
    });

    test('keeps unsupported schema data intact for recovery inspection', () async {
      const unsupported = <String, Object?>{
        'schemaId': 'kaysir.pos.order_outbox.v99',
        'schemaVersion': 99,
        'entries': <Object?>[],
      };
      await store.write(unsupported);

      final persisted = await store.read();
      expect(
        () => const POSOrderSaveOutboxCodec().decode(persisted!),
        throwsFormatException,
      );

      expect(await store.read(), unsupported);
    });
  });
}
