import 'package:alhambra_plugin_host/alhambra_plugin_host.dart';
import 'package:flutter_test/flutter_test.dart';

DashboardPreferenceScope _scope({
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

void main() {
  group('DashboardPreferenceScope', () {
    test('requires all partition identifiers', () {
      expect(
        () => DashboardPreferenceScope(
          productId: 'erp',
          dashboardId: 'overview',
          tenantId: ' ',
          scope: DashboardPreferenceScopeType.user,
          scopeId: 'user-a',
        ),
        throwsArgumentError,
      );
    });

    test('separates tenant, product, dashboard and scope identity', () {
      expect(_scope(), isNot(_scope(tenant: 'tenant-b')));
      expect(
        _scope(),
        isNot(_scope(type: DashboardPreferenceScopeType.workspace)),
      );
      expect(_scope(), isNot(_scope(id: 'user-b')));
    });
  });

  group('DashboardLayoutPreference', () {
    test('preserves order and rejects empty or duplicate IDs', () {
      final value = DashboardLayoutPreference(sectionIds: ['sales', 'orders']);
      expect(value.sectionIds, ['sales', 'orders']);
      expect(
        () => DashboardLayoutPreference(sectionIds: ['sales', 'sales']),
        throwsArgumentError,
      );
      expect(
        () => DashboardLayoutPreference(sectionIds: [' ']),
        throwsArgumentError,
      );
    });
  });

  group('DashboardPreferenceCodec', () {
    test('round trips the current versioned envelope', () {
      final codec = DashboardPreferenceCodec(migrations: const {});
      final value = DashboardLayoutPreference(sectionIds: ['sales', 'orders']);
      expect(codec.decode(codec.encode(value)), value);
    });

    test('migrates one schema at a time', () {
      final codec = DashboardPreferenceCodec(
        migrations: {
          0: (previous) => {
                'schemaVersion': 1,
                'sectionIds': previous['sections'],
              },
        },
      );
      expect(
        codec.decode('{"schemaVersion":0,"sections":["sales","orders"]}'),
        DashboardLayoutPreference(sectionIds: ['sales', 'orders']),
      );
    });

    test('rejects missing migration and future schema', () {
      final codec = DashboardPreferenceCodec(migrations: const {});
      expect(
        () => codec.decode('{"schemaVersion":0,"sectionIds":[]}'),
        throwsFormatException,
      );
      expect(
        () => codec.decode('{"schemaVersion":2,"sectionIds":[]}'),
        throwsFormatException,
      );
    });

    test('rejects a migration that skips a version', () {
      final codec = DashboardPreferenceCodec(
        migrations: {
          0: (previous) => {
                'schemaVersion': 2,
                'sectionIds': <String>[],
              },
        },
        currentSchemaVersion: 2,
      );
      expect(
        () => codec.decode('{"schemaVersion":0,"sections":[]}'),
        throwsFormatException,
      );
    });
  });

  group('InMemoryDashboardPreferenceStore', () {
    test('creates, loads and updates using the expected revision', () async {
      final store = InMemoryDashboardPreferenceStore();
      final scope = _scope();
      final first = await store.save(
        scope,
        preference: DashboardLayoutPreference(sectionIds: ['sales']),
        expectedRevision: null,
      );
      expect(first, isA<DashboardPreferenceWriteSuccess>());
      final firstSnapshot =
          (first as DashboardPreferenceWriteSuccess).snapshot;

      final loaded = await store.load(scope);
      expect(loaded, firstSnapshot);

      final second = await store.save(
        scope,
        preference: DashboardLayoutPreference(sectionIds: ['orders']),
        expectedRevision: firstSnapshot.revision,
      );
      expect(second, isA<DashboardPreferenceWriteSuccess>());
      expect(
        (second as DashboardPreferenceWriteSuccess)
            .snapshot
            .preference
            .sectionIds,
        ['orders'],
      );
    });

    test(
      'returns current snapshot on stale revision without overwriting',
      () async {
      final store = InMemoryDashboardPreferenceStore();
      final scope = _scope();
      final created = await store.save(
        scope,
        preference: DashboardLayoutPreference(sectionIds: ['sales']),
        expectedRevision: null,
      ) as DashboardPreferenceWriteSuccess;

      final conflict = await store.save(
        scope,
        preference: DashboardLayoutPreference(sectionIds: ['orders']),
        expectedRevision: 'stale-revision',
      );
      expect(conflict, isA<DashboardPreferenceWriteConflict>());
      expect(
        (conflict as DashboardPreferenceWriteConflict).current,
        created.snapshot,
      );
      expect((await store.load(scope))!.preference.sectionIds, ['sales']);
    });

    test(
      'isolates user and workspace preferences and tenant partitions',
      () async {
      final store = InMemoryDashboardPreferenceStore();
      await store.save(
        _scope(),
        preference: DashboardLayoutPreference(sectionIds: ['personal']),
        expectedRevision: null,
      );
      await store.save(
        _scope(type: DashboardPreferenceScopeType.workspace, id: 'workspace-a'),
        preference: DashboardLayoutPreference(sectionIds: ['shared']),
        expectedRevision: null,
      );
      await store.save(
        _scope(tenant: 'tenant-b'),
        preference: DashboardLayoutPreference(sectionIds: ['other-tenant']),
        expectedRevision: null,
      );

      expect((await store.load(_scope()))!.preference.sectionIds, ['personal']);
      expect(
        (await store.load(_scope(
          type: DashboardPreferenceScopeType.workspace,
          id: 'workspace-a',
        )))!
            .preference
            .sectionIds,
        ['shared'],
      );
      expect(
        (await store.load(_scope(tenant: 'tenant-b')))!
            .preference
            .sectionIds,
        ['other-tenant'],
      );
    });
  });
}
