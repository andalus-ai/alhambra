import 'package:alhambra_data/alhambra_data.dart';
import 'package:alhambra_data_sqlite/alhambra_data_sqlite.dart';
import 'package:test/test.dart';

Future<Sqlite3Database> _openDb() async {
  final db = Sqlite3Database.memory();
  await db.open();
  return db;
}

LocalRecord _record({
  required String id,
  String? organizationId,
  SyncRecordState state = SyncRecordState.synced,
}) =>
    LocalRecord(
      resourceType: 'workspace',
      resourceId: id,
      organizationId: organizationId,
      updatedAt: DateTime.utc(2026, 1, 1),
      state: state,
      payload: {'id': id},
    );

void main() {
  group('Sqlite3LocalRecordStore tenant scope', () {
    late Sqlite3Database db;
    late Sqlite3LocalRecordStore store;

    setUp(() async {
      db = await _openDb();
      store = Sqlite3LocalRecordStore(db);
      await store.init();
    });
    tearDown(() => db.close());

    test('tenant named underscore does not collide with global scope', () async {
      await store.save(_record(id: 'same', organizationId: '_'));
      await store.save(_record(id: 'same'));

      expect(
        (await store.get(
          resourceType: 'workspace',
          resourceId: 'same',
          organizationId: '_',
        ))?.organizationId,
        '_',
      );
      expect(
        await store.get(resourceType: 'workspace', resourceId: 'same'),
        isNotNull,
      );
      expect(await store.count, 2);
    });

    test('tenant IDs containing delimiters round-trip without aliasing', () async {
      await store.save(_record(id: 'same', organizationId: 'a/b:%'));
      await store.save(_record(id: 'same', organizationId: 'a'));

      expect(
        (await store.get(
          resourceType: 'workspace',
          resourceId: 'same',
          organizationId: 'a/b:%',
        ))?.organizationId,
        'a/b:%',
      );
      expect(await store.listForOrg('a'), hasLength(1));
      expect(await store.count, 2);
    });

    test('pending records can be read for exactly one organization', () async {
      await store.save(_record(
        id: 'a',
        organizationId: 'org-A',
        state: SyncRecordState.pendingSync,
      ));
      await store.save(_record(
        id: 'b',
        organizationId: 'org-B',
        state: SyncRecordState.pendingSync,
      ));
      await store.save(_record(
        id: 'global',
        state: SyncRecordState.pendingSync,
      ));

      expect(
        (await store.pendingSyncRecordsForOrg('org-A'))
            .map((r) => r.resourceId),
        ['a'],
      );
      expect(await store.pendingSyncRecords, hasLength(3));
    });

    test('legacy scope migration preserves global and tenant rows', () async {
      final legacyDb = await _openDb();
      try {
        final legacyStore = Sqlite3LocalRecordStore(legacyDb);
        await legacyDb.execute('''
          CREATE TABLE local_records (
            org_id TEXT NOT NULL,
            resource_type TEXT NOT NULL,
            resource_id TEXT NOT NULL,
            version INTEGER,
            etag TEXT,
            updated_at TEXT NOT NULL,
            server_updated_at TEXT,
            state TEXT NOT NULL DEFAULT 'synced',
            deleted INTEGER NOT NULL DEFAULT 0,
            payload TEXT,
            PRIMARY KEY (org_id, resource_type, resource_id)
          )
        ''');
        await legacyDb.execute('''
          INSERT INTO local_records
            (org_id, resource_type, resource_id, updated_at, state, deleted)
          VALUES
            ('_', 'workspace', 'global-legacy', '2026-01-01T00:00:00.000Z', 'synced', 0),
            ('org-A', 'workspace', 'tenant-legacy', '2026-01-01T00:00:00.000Z', 'synced', 0)
        ''');

        await legacyStore.init();

        expect(
          (await legacyStore.get(
            resourceType: 'workspace',
            resourceId: 'global-legacy',
          ))?.organizationId,
          isNull,
        );
        expect(
          (await legacyStore.get(
            resourceType: 'workspace',
            resourceId: 'tenant-legacy',
            organizationId: 'org-A',
          ))?.organizationId,
          'org-A',
        );

        // Re-running init must not encode already migrated values a second time.
        await legacyStore.init();
        expect(
          (await legacyStore.get(
            resourceType: 'workspace',
            resourceId: 'tenant-legacy',
            organizationId: 'org-A',
          ))?.organizationId,
          'org-A',
        );
      } finally {
        await legacyDb.close();
      }
    });
  });
}
