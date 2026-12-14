import 'package:alhambra_data_sqlite/alhambra_data_sqlite.dart';
import 'package:alhambra_plugin_host/alhambra_plugin_host.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Sqlite3Database database;
  late DashboardPreferenceCodec codec;
  late DatabaseDashboardPreferenceStore store;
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

  setUp(() async {
    database = Sqlite3Database.memory();
    await database.open();
    codec = DashboardPreferenceCodec(migrations: const {});
    revision = 0;
    store = DatabaseDashboardPreferenceStore(
      database: database,
      codec: codec,
      revisionGenerator: () => 'revision-${++revision}',
    );
    await store.initialize();
  });

  tearDown(() async {
    await database.close();
  });

  test('persists and reloads a scoped preference', () async {
    final result = await store.save(
      scope(),
      preference: DashboardLayoutPreference(sectionIds: ['sales', 'orders']),
      expectedRevision: null,
    );

    expect(result, isA<DashboardPreferenceWriteSuccess>());
    final saved = (result as DashboardPreferenceWriteSuccess).snapshot;
    expect(saved.revision, 'revision-1');
    expect(saved.schemaVersion, 1);

    final loaded = await store.load(scope());
    expect(loaded, saved);
    expect(loaded!.preference.sectionIds, ['sales', 'orders']);
  });

  test('rejects create over an existing row and preserves its value', () async {
    await store.save(
      scope(),
      preference: DashboardLayoutPreference(sectionIds: ['sales']),
      expectedRevision: null,
    );

    final conflict = await store.save(
      scope(),
      preference: DashboardLayoutPreference(sectionIds: ['orders']),
      expectedRevision: null,
    );

    expect(conflict, isA<DashboardPreferenceWriteConflict>());
    expect(
      (conflict as DashboardPreferenceWriteConflict)
          .current!
          .preference
          .sectionIds,
      ['sales'],
    );
  });

  test(
    'rejects stale revisions and allows a current revision update',
    () async {
    final created = await store.save(
      scope(),
      preference: DashboardLayoutPreference(sectionIds: ['sales']),
      expectedRevision: null,
    ) as DashboardPreferenceWriteSuccess;

    final stale = await store.save(
      scope(),
      preference: DashboardLayoutPreference(sectionIds: ['stale']),
      expectedRevision: 'old-revision',
    );
    expect(stale, isA<DashboardPreferenceWriteConflict>());
    expect((await store.load(scope()))!.preference.sectionIds, ['sales']);

    final updated = await store.save(
      scope(),
      preference: DashboardLayoutPreference(sectionIds: ['orders']),
      expectedRevision: created.snapshot.revision,
    );
    expect(updated, isA<DashboardPreferenceWriteSuccess>());
    expect((await store.load(scope()))!.preference.sectionIds, ['orders']);
  });

  test('isolates tenants and user/workspace scope partitions', () async {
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
      preference: DashboardLayoutPreference(sectionIds: ['tenant-b']),
      expectedRevision: null,
    );

    expect((await store.load(scope()))!.preference.sectionIds, ['personal']);
    expect(
      (await store.load(
        scope(
          type: DashboardPreferenceScopeType.workspace,
          id: 'workspace-a',
        ),
      ))!
          .preference
          .sectionIds,
      ['shared'],
    );
    expect(
      (await store.load(scope(tenant: 'tenant-b')))!.preference.sectionIds,
      ['tenant-b'],
    );
  });

  test('reads and migrates a previously stored schema version', () async {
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

    final migratingStore = DatabaseDashboardPreferenceStore(
      database: database,
      codec: DashboardPreferenceCodec(
        migrations: {
          0: (previous) => {
                'schemaVersion': 1,
                'sectionIds': previous['sections'],
              },
        },
      ),
      revisionGenerator: () => 'next-revision',
    );

    final loaded = await migratingStore.load(scope());
    expect(loaded!.revision, 'legacy-revision');
    expect(loaded.schemaVersion, 0);
    expect(loaded.preference.sectionIds, ['legacy']);
  });
}
