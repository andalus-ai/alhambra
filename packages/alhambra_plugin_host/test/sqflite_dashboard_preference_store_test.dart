import 'dart:async';
import 'dart:io';

import 'package:alhambra_data_sqflite/alhambra_data_sqflite.dart';
import 'package:alhambra_plugin_host/alhambra_plugin_host.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Directory directory;
  late SqfliteDatabase database;
  late DashboardPreferenceCodec codec;
  late SqliteDashboardPreferenceStore store;
  var revision = 0;

  DashboardPreferenceScope scope({
    String tenant = 'tenant-a',
    DashboardPreferenceScopeType type = DashboardPreferenceScopeType.user,
    String id = 'user-a',
  }) =>
      DashboardPreferenceScope(
        productId: 'erp',
        dashboardId: 'overview',
        tenantId: tenant,
        scope: type,
        scopeId: id,
      );

  SqliteDashboardPreferenceStore createStore() => SqliteDashboardPreferenceStore(
        database: database,
        codec: codec,
        revisionGenerator: () => 'sqflite-revision-${++revision}',
      );

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('alhambra-dashboard-');
    database = SqfliteDatabase(
      path: '${directory.path}/preferences.sqlite',
      factory: databaseFactoryFfi,
      singleInstance: false,
      onConfigure: (db) async {
        await db.execute('PRAGMA busy_timeout = 10000');
      },
    );
    await database.open();
    codec = DashboardPreferenceCodec(migrations: const {});
    revision = 0;
    store = createStore();
    await store.initialize();
  });

  tearDown(() async {
    await database.close();
    await directory.delete(recursive: true);
  });

  test('preference survives closing and reopening the adapter', () async {
    final saved = await store.save(
      scope(),
      preference: DashboardLayoutPreference(sectionIds: ['sales', 'orders']),
      expectedRevision: null,
    ) as DashboardPreferenceWriteSuccess;

    await database.close();
    database = SqfliteDatabase(
      path: '${directory.path}/preferences.sqlite',
      factory: databaseFactoryFfi,
      singleInstance: false,
      onConfigure: (db) async {
        await db.execute('PRAGMA busy_timeout = 10000');
      },
    );
    await database.open();
    store = createStore();

    final loaded = await store.load(scope());
    expect(loaded, saved.snapshot);
    expect(loaded!.preference.sectionIds, ['sales', 'orders']);
  });

  test('create-only write conflicts preserve the original snapshot', () async {
    final original = await store.save(
      scope(),
      preference: DashboardLayoutPreference(sectionIds: ['sales']),
      expectedRevision: null,
    ) as DashboardPreferenceWriteSuccess;

    final conflict = await store.save(
      scope(),
      preference: DashboardLayoutPreference(sectionIds: ['orders']),
      expectedRevision: null,
    ) as DashboardPreferenceWriteConflict;

    expect(conflict.current, original.snapshot);
    expect((await store.load(scope()))!.preference.sectionIds, ['sales']);
  });

  test('stale revision cannot overwrite a newer layout', () async {
    final original = await store.save(
      scope(),
      preference: DashboardLayoutPreference(sectionIds: ['sales']),
      expectedRevision: null,
    ) as DashboardPreferenceWriteSuccess;

    final current = await store.save(
      scope(),
      preference: DashboardLayoutPreference(sectionIds: ['orders']),
      expectedRevision: original.snapshot.revision,
    ) as DashboardPreferenceWriteSuccess;

    final stale = await store.save(
      scope(),
      preference: DashboardLayoutPreference(sectionIds: ['inventory']),
      expectedRevision: original.snapshot.revision,
    ) as DashboardPreferenceWriteConflict;

    expect(stale.current, current.snapshot);
    expect((await store.load(scope()))!.preference.sectionIds, ['orders']);
  });

  test('tenant and user/workspace scopes remain isolated', () async {
    await store.save(
      scope(),
      preference: DashboardLayoutPreference(sectionIds: ['personal']),
      expectedRevision: null,
    );
    await store.save(
      scope(type: DashboardPreferenceScopeType.workspace, id: 'workspace-a'),
      preference: DashboardLayoutPreference(sectionIds: ['shared']),
      expectedRevision: null,
    );
    await store.save(
      scope(tenant: 'tenant-b'),
      preference: DashboardLayoutPreference(sectionIds: ['other-tenant']),
      expectedRevision: null,
    );

    expect((await store.load(scope()))!.preference.sectionIds, ['personal']);
    expect(
      (await store.load(
        scope(type: DashboardPreferenceScopeType.workspace, id: 'workspace-a'),
      ))!
          .preference
          .sectionIds,
      ['shared'],
    );
    expect(
      (await store.load(scope(tenant: 'tenant-b')))!
          .preference
          .sectionIds,
      ['other-tenant'],
    );
  });

  test('legacy payload is decoded through explicit codec migration', () async {
    await database.execute('''
      INSERT INTO alhambra_dashboard_preferences (
        product_id, dashboard_id, tenant_id, scope_type, scope_id,
        payload, schema_version, revision
      ) VALUES (
        :productId, :dashboardId, :tenantId, :scopeType, :scopeId,
        :payload, :schemaVersion, :revision
      )
    ''', parameters: {
      'productId': 'erp',
      'dashboardId': 'overview',
      'tenantId': 'tenant-a',
      'scopeType': 'user',
      'scopeId': 'user-a',
      'payload': '{"schemaVersion":0,"sections":["legacy"]}',
      'schemaVersion': 0,
      'revision': 'legacy-revision',
    });

    final migratingStore = SqliteDashboardPreferenceStore(
      database: database,
      codec: DashboardPreferenceCodec(
        migrations: {
          0: (previous) => {
                'schemaVersion': 1,
                'sectionIds': previous['sections'],
              },
        },
      ),
      revisionGenerator: () => 'migrated-revision',
    );

    final loaded = await migratingStore.load(scope());
    expect(loaded!.revision, 'legacy-revision');
    expect(loaded.preference.sectionIds, ['legacy']);
  });

  test(
    'independent connections serialize create-only compare-and-set',
    () async {
      final peerDatabase = SqfliteDatabase(
        path: '${directory.path}/preferences.sqlite',
        factory: databaseFactoryFfi,
        singleInstance: false,
        onConfigure: (db) async {
          await db.execute('PRAGMA busy_timeout = 10000');
        },
      );
      await peerDatabase.open();
      final peerStore = SqliteDashboardPreferenceStore(
        database: peerDatabase,
        codec: codec,
        revisionGenerator: () => 'peer-create-revision',
      );

      try {
        final results = await Future.wait([
          store.save(
            scope(),
            preference: DashboardLayoutPreference(sectionIds: ['writer-a']),
            expectedRevision: null,
          ),
          peerStore.save(
            scope(),
            preference: DashboardLayoutPreference(sectionIds: ['writer-b']),
            expectedRevision: null,
          ),
        ]);

        final successes = results.whereType<DashboardPreferenceWriteSuccess>();
        final conflicts = results.whereType<DashboardPreferenceWriteConflict>();
        expect(successes, hasLength(1));
        expect(conflicts, hasLength(1));

        final persisted = await store.load(scope());
        expect(persisted, isNotNull);
        expect(conflicts.single.current?.revision, persisted!.revision);
        expect(
          conflicts.single.current?.preference.sectionIds,
          persisted.preference.sectionIds,
        );
        expect(persisted.preference.sectionIds, hasLength(1));
        expect(
          ['writer-a', 'writer-b'],
          contains(persisted.preference.sectionIds.single),
        );
      } finally {
        await peerDatabase.close();
      }
    },
  );

  test(
    'independent connections reject one of two stale concurrent updates',
    () async {
      final created = await store.save(
        scope(),
        preference: DashboardLayoutPreference(sectionIds: ['initial']),
        expectedRevision: null,
      ) as DashboardPreferenceWriteSuccess;

      final peerDatabase = SqfliteDatabase(
        path: '${directory.path}/preferences.sqlite',
        factory: databaseFactoryFfi,
        singleInstance: false,
        onConfigure: (db) async {
          await db.execute('PRAGMA busy_timeout = 10000');
        },
      );
      await peerDatabase.open();
      final peerStore = SqliteDashboardPreferenceStore(
        database: peerDatabase,
        codec: codec,
        revisionGenerator: () => 'peer-update-revision',
      );

      try {
        final leftRead = await store.load(scope());
        final rightRead = await peerStore.load(scope());
        expect(leftRead?.revision, created.snapshot.revision);
        expect(rightRead?.revision, created.snapshot.revision);

        final results = await Future.wait([
          store.save(
            scope(),
            preference:
                DashboardLayoutPreference(sectionIds: ['left-update']),
            expectedRevision: leftRead!.revision,
          ),
          peerStore.save(
            scope(),
            preference:
                DashboardLayoutPreference(sectionIds: ['right-update']),
            expectedRevision: rightRead!.revision,
          ),
        ]);

        final successes = results.whereType<DashboardPreferenceWriteSuccess>();
        final conflicts = results.whereType<DashboardPreferenceWriteConflict>();
        expect(successes, hasLength(1));
        expect(conflicts, hasLength(1));

        final persisted = await store.load(scope());
        expect(persisted, isNotNull);
        expect(conflicts.single.current?.revision, persisted!.revision);
        expect(
          conflicts.single.current?.preference.sectionIds,
          persisted.preference.sectionIds,
        );
        expect(persisted.preference.sectionIds, hasLength(1));
        expect(
          ['left-update', 'right-update'],
          contains(persisted.preference.sectionIds.single),
        );
      } finally {
        await peerDatabase.close();
      }
    },
  );

  test(
    'busy SQLite writer fails visibly and succeeds only after explicit retry',
    () async {
      final original = await store.save(
        scope(),
        preference: DashboardLayoutPreference(sectionIds: ['stable']),
        expectedRevision: null,
      ) as DashboardPreferenceWriteSuccess;

      final blockerDatabase = SqfliteDatabase(
        path: '${directory.path}/preferences.sqlite',
        factory: databaseFactoryFfi,
        singleInstance: false,
        onConfigure: (db) async {
          await db.execute('PRAGMA busy_timeout = 10000');
        },
      );
      await blockerDatabase.open();

      final lockAcquired = Completer<void>();
      final releaseLock = Completer<void>();
      final lockFuture = blockerDatabase.transaction((tx) async {
        await tx.execute(
          'UPDATE alhambra_dashboard_preferences '
          'SET payload = payload WHERE product_id = :productId',
          parameters: {'productId': 'erp'},
        );
        lockAcquired.complete();
        await releaseLock.future;
      });

      try {
        await lockAcquired.future;
        await database.execute('PRAGMA busy_timeout = 50');

        await expectLater(
          store.save(
            scope(),
            preference: DashboardLayoutPreference(sectionIds: ['contended']),
            expectedRevision: original.snapshot.revision,
          ),
          throwsA(isA<Exception>()),
        );
      } finally {
        if (!releaseLock.isCompleted) releaseLock.complete();
        await lockFuture;
        await blockerDatabase.close();
      }

      final unchanged = await store.load(scope());
      expect(unchanged, original.snapshot);
      expect(unchanged!.preference.sectionIds, ['stable']);

      final deliberateRetry = await store.save(
        scope(),
        preference: DashboardLayoutPreference(sectionIds: ['after-release']),
        expectedRevision: original.snapshot.revision,
      ) as DashboardPreferenceWriteSuccess;
      expect(
        deliberateRetry.snapshot.preference.sectionIds,
        ['after-release'],
      );
      expect(
        (await store.load(scope()))!.revision,
        deliberateRetry.snapshot.revision,
      );
    },
  );
}
