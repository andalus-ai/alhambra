import 'dart:convert';
import 'dart:io';

import 'package:alhambra_commerce_pos_bootstrap/alhambra_commerce_pos_bootstrap.dart';
import 'package:alhambra_commerce_pos_domain/alhambra_commerce_pos_domain.dart';
import 'package:alhambra_commerce_pos_sembast/alhambra_commerce_pos_sembast.dart';
import 'package:alhambra_commerce_pos_storage/alhambra_commerce_pos_storage.dart';
import 'package:sembast/sembast.dart' show Database, StoreRef;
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
      const codec = POSOrderSaveOutboxCodec();
      final snapshot = codec.encode(
        const POSOrderSaveOutbox.empty(),
        encodedAt: DateTime.utc(2026, 12, 15),
      );

      await store.write(snapshot);

      final persisted = await store.read();
      expect(persisted, snapshot);
      expect(codec.decode(persisted!), isA<POSOrderSaveOutbox>());
    });

    test('snapshot survives closing and reopening the file database', () async {
      const snapshot = <String, Object?>{
        'schemaVersion': 'kaysir.pos.order_outbox.v1',
        'encodedAt': '2026-12-15T00:00:00.000Z',
        'entryCount': 0,
        'entries': <Object?>[],
        'activityCount': 0,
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

    test('reports absent only after a successful missing-record lookup', () async {
      expect(
        await store.inspectSnapshot(),
        isA<POSOrderSaveOutboxSnapshotAbsent>(),
      );
    });

    test('reports present for an existing empty snapshot', () async {
      await store.write(const <String, Object?>{});

      final result = await store.inspectSnapshot();

      expect(result, isA<POSOrderSaveOutboxSnapshotPresent>());
      expect(
        (result as POSOrderSaveOutboxSnapshotPresent).snapshot,
        isEmpty,
      );
    });

    test('reports present with the stored snapshot', () async {
      const snapshot = <String, Object?>{
        'revision': 4,
        'entries': <Object?>[],
      };
      await store.write(snapshot);

      final result = await store.inspectSnapshot();

      expect(result, isA<POSOrderSaveOutboxSnapshotPresent>());
      expect(
        (result as POSOrderSaveOutboxSnapshotPresent).snapshot,
        snapshot,
      );
    });

    test('reports unknown when the stored record is unreadable', () async {
      // Simulate a record written outside this adapter with an incompatible
      // value type. A typed Map read must not turn this into "absent".
      final rawStore = StoreRef<String, Object?>(
        SembastPOSOrderSaveOutboxSnapshotStore.defaultStoreName,
      );
      await rawStore
          .record(SembastPOSOrderSaveOutboxSnapshotStore.defaultRecordKey)
          .put(database, 'not-a-snapshot-map');

      expect(
        await store.inspectSnapshot(),
        isA<POSOrderSaveOutboxSnapshotUnknown>(),
      );
    });

    test(
      'maps absent snapshot to shared outbox-records absence evidence',
      () async {
      final observation = await store.inspectOutboxRecordsEvidence();

      expect(observation.kind, POSOutboxBootstrapEvidenceKind.outboxRecords);
      expect(observation.status, POSOutboxBootstrapEvidenceStatus.absent);
    });

    test(
      'maps an empty snapshot to positive outbox-records evidence',
      () async {
      await store.write(const <String, Object?>{});

      final observation = await store.inspectOutboxRecordsEvidence();

      expect(observation.kind, POSOutboxBootstrapEvidenceKind.outboxRecords);
      expect(observation.status, POSOutboxBootstrapEvidenceStatus.present);
    });

    test(
      'maps an unreadable snapshot to unknown bootstrap evidence',
      () async {
      final rawStore = StoreRef<String, Object?>(
        SembastPOSOrderSaveOutboxSnapshotStore.defaultStoreName,
      );
      await rawStore
          .record(SembastPOSOrderSaveOutboxSnapshotStore.defaultRecordKey)
          .put(database, 'not-a-snapshot-map');

      final observation = await store.inspectOutboxRecordsEvidence();

      expect(observation.kind, POSOutboxBootstrapEvidenceKind.outboxRecords);
      expect(observation.status, POSOutboxBootstrapEvidenceStatus.unknown);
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
      final concurrentResult = await store.read();
      expect(concurrentResult, anyOf(equals(first), equals(second)));

      await store.write(final);

      expect(await store.read(), final);
    });

    test('keeps unsupported schema data intact for recovery inspection', () async {
      const unsupported = <String, Object?>{
        'schemaVersion': 'kaysir.pos.order_outbox.v99',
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
