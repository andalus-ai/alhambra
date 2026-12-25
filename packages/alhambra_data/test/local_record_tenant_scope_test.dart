import 'package:alhambra_data/alhambra_data.dart';
import 'package:test/test.dart';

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
  group('InMemoryLocalRecordStore tenant scope', () {
    late InMemoryLocalRecordStore store;

    setUp(() => store = InMemoryLocalRecordStore());

    test('tenant named underscore does not collide with global scope', () {
      store.save(_record(id: 'same', organizationId: '_'));
      store.save(_record(id: 'same'));

      expect(
        store.get(
          resourceType: 'workspace',
          resourceId: 'same',
          organizationId: '_',
        )?.organizationId,
        '_',
      );
      expect(
        store.get(resourceType: 'workspace', resourceId: 'same'),
        isNotNull,
      );
      expect(store.count, 2);
    });

    test('composite key does not collide on delimiter characters', () {
      store.save(
        LocalRecord(
          resourceType: 'c',
          resourceId: 'd',
          organizationId: 'a/b',
          updatedAt: DateTime.utc(2026, 1, 1),
          payload: const {},
        ),
      );
      store.save(
        LocalRecord(
          resourceType: 'b/c',
          resourceId: 'd',
          organizationId: 'a',
          updatedAt: DateTime.utc(2026, 1, 1),
          payload: const {},
        ),
      );

      expect(store.count, 2);
    });

    test('pending records can be read for exactly one organization', () {
      store.save(_record(
        id: 'a',
        organizationId: 'org-A',
        state: SyncRecordState.pendingSync,
      ));
      store.save(_record(
        id: 'b',
        organizationId: 'org-B',
        state: SyncRecordState.pendingSync,
      ));
      store.save(_record(
        id: 'global',
        state: SyncRecordState.pendingSync,
      ));

      expect(
        store.pendingSyncRecordsForOrg('org-A').map((r) => r.resourceId),
        ['a'],
      );
      expect(store.pendingSyncRecords, hasLength(3));
    });
  });
}
