import 'dart:io';

import 'package:alhambra_commerce_pos_bootstrap/alhambra_commerce_pos_bootstrap.dart';
import 'package:alhambra_commerce_pos_sembast/alhambra_commerce_pos_sembast.dart';
import 'package:sembast/sembast.dart';
import 'package:sembast/sembast_io.dart';
import 'package:test/test.dart';

void main() {
  group('SembastPOSOutboxBootstrapJournalStore', () {
    late Directory directory;
    late Database database;
    late SembastPOSOutboxBootstrapJournalStore journalStore;
    late POSOutboxBootstrapScope scope;

    setUp(() async {
      directory = await Directory.systemTemp.createTemp('alhambra-pos-bootstrap-');
      database = await databaseFactoryIo.openDatabase(
        '${directory.path}/bootstrap.db',
      );
      journalStore = SembastPOSOutboxBootstrapJournalStore(database);
      scope = POSOutboxBootstrapScope(
        tenantId: 'tenant-a',
        storeId: 'store-a',
      );
    });

    tearDown(() async {
      await database.close();
      await directory.delete(recursive: true);
    });

    POSOutboxBootstrapJournal reserved({int revision = 0}) =>
        POSOutboxBootstrapJournal(
          scope: scope,
          storeUuid: 'store-uuid-a',
          intentId: 'intent-a',
          revision: revision,
          state: POSOutboxBootstrapState.reservedNew,
        );

    test('creates revision zero and survives database reopen', () async {
      await journalStore.compareAndSetJournal(
        next: reserved(),
        expectedRevision: -1,
      );
      expect(await journalStore.readJournal(scope), reserved());

      await database.close();
      database = await databaseFactoryIo.openDatabase(
        '${directory.path}/bootstrap.db',
      );
      journalStore = SembastPOSOutboxBootstrapJournalStore(database);

      expect(await journalStore.readJournal(scope), reserved());
    });

    test('rejects stale concurrent compare-and-set writers', () async {
      await journalStore.compareAndSetJournal(
        next: reserved(),
        expectedRevision: -1,
      );
      final first = POSOutboxBootstrapJournal(
        scope: scope,
        storeUuid: 'store-uuid-a',
        intentId: 'intent-a',
        revision: 1,
        state: POSOutboxBootstrapState.keyCreatedPendingCommit,
      );
      final second = POSOutboxBootstrapJournal(
        scope: scope,
        storeUuid: 'store-uuid-a',
        intentId: 'intent-a',
        revision: 1,
        state: POSOutboxBootstrapState.recoveryRequired,
      );

      final outcomes = await Future.wait([
        journalStore
            .compareAndSetJournal(next: first, expectedRevision: 0)
            .then<Object?>((value) => value)
            .catchError((Object error) => error),
        journalStore
            .compareAndSetJournal(next: second, expectedRevision: 0)
            .then<Object?>((value) => value)
            .catchError((Object error) => error),
      ]);

      expect(outcomes.whereType<POSOutboxBootstrapJournal>(), hasLength(1));
      expect(outcomes.whereType<StateError>(), hasLength(1));
      expect((await journalStore.readJournal(scope))!.revision, 1);
    });

    test('rejects identity changes and preserves committed journal', () async {
      await journalStore.compareAndSetJournal(
        next: reserved(),
        expectedRevision: -1,
      );
      final changedIdentity = POSOutboxBootstrapJournal(
        scope: scope,
        storeUuid: 'different-store-uuid',
        intentId: 'intent-a',
        revision: 1,
        state: POSOutboxBootstrapState.keyCreatedPendingCommit,
      );

      await expectLater(
        journalStore.compareAndSetJournal(
          next: changedIdentity,
          expectedRevision: 0,
        ),
        throwsStateError,
      );
      expect(await journalStore.readJournal(scope), reserved());
    });

    test('rejects invalid transitions and preserves committed journal', () async {
      await journalStore.compareAndSetJournal(
        next: reserved(),
        expectedRevision: -1,
      );
      final backwards = POSOutboxBootstrapJournal(
        scope: scope,
        storeUuid: 'store-uuid-a',
        intentId: 'intent-a',
        revision: 1,
        state: POSOutboxBootstrapState.ready,
      );

      await expectLater(
        journalStore.compareAndSetJournal(
          next: backwards,
          expectedRevision: 0,
        ),
        throwsStateError,
      );
      expect(await journalStore.readJournal(scope), reserved());
    });

    test('keeps journals isolated by tenant and store scope', () async {
      await journalStore.compareAndSetJournal(
        next: reserved(),
        expectedRevision: -1,
      );
      final otherScope = POSOutboxBootstrapScope(
        tenantId: 'tenant-b',
        storeId: 'store-a',
      );
      expect(await journalStore.readJournal(otherScope), isNull);
    });
  });
}
