import 'package:alhambra_data_sqflite/alhambra_data_sqflite.dart';
import 'package:alhambra_plugin_host/alhambra_plugin_host.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:sqflite/sqflite.dart' show deleteDatabase, getDatabasesPath;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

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

  testWidgets(
    'native dashboard preferences persist and enforce scoped compare-and-set',
    (tester) async {
      final directory = await getDatabasesPath();
      final path = '$directory/alhambra_dashboard_preferences_m20.sqlite';
      await deleteDatabase(path);

      var revision = 0;
      final codec = DashboardPreferenceCodec(migrations: const {});
      SqfliteDatabase createDatabase() => SqfliteDatabase(path: path);
      SqliteDashboardPreferenceStore createStore(SqfliteDatabase database) =>
          SqliteDashboardPreferenceStore(
            database: database,
            codec: codec,
            revisionGenerator: () => 'native-revision-${++revision}',
          );

      var database = createDatabase();
      try {
        await database.open();
        var store = createStore(database);
        await store.initialize();

        final created = await store.save(
          scope(),
          preference: DashboardLayoutPreference(
            sectionIds: ['sales', 'orders'],
          ),
          expectedRevision: null,
        );
        expect(created, isA<DashboardPreferenceWriteSuccess>());
        final initial = (created as DashboardPreferenceWriteSuccess).snapshot;

        final duplicateCreate = await store.save(
          scope(),
          preference: DashboardLayoutPreference(sectionIds: ['inventory']),
          expectedRevision: null,
        );
        expect(duplicateCreate, isA<DashboardPreferenceWriteConflict>());
        expect(
          (duplicateCreate as DashboardPreferenceWriteConflict)
              .current!
              .revision,
          initial.revision,
        );

        final updated = await store.save(
          scope(),
          preference: DashboardLayoutPreference(sectionIds: ['orders']),
          expectedRevision: initial.revision,
        );
        expect(updated, isA<DashboardPreferenceWriteSuccess>());
        final current = (updated as DashboardPreferenceWriteSuccess).snapshot;

        final stale = await store.save(
          scope(),
          preference: DashboardLayoutPreference(sectionIds: ['stale-write']),
          expectedRevision: initial.revision,
        );
        expect(stale, isA<DashboardPreferenceWriteConflict>());
        expect(
          (stale as DashboardPreferenceWriteConflict).current!.revision,
          current.revision,
        );

        await store.save(
          scope(type: DashboardPreferenceScopeType.workspace, id: 'workspace-a'),
          preference: DashboardLayoutPreference(sectionIds: ['shared']),
          expectedRevision: null,
        );
        await store.save(
          scope(tenant: 'tenant-b'),
          preference: DashboardLayoutPreference(sectionIds: ['isolated']),
          expectedRevision: null,
        );

        await database.close();
        database = createDatabase();
        await database.open();
        store = createStore(database);

        final reloaded = await store.load(scope());
        expect(reloaded, current);
        expect(reloaded!.preference.sectionIds, ['orders']);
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
          ['isolated'],
        );
      } finally {
        await database.close();
        await deleteDatabase(path);
      }
    },
  );

  testWidgets(
    'native independent connections enforce concurrent preference CAS',
    (tester) async {
      final directory = await getDatabasesPath();
      final path = '$directory/alhambra_dashboard_preferences_m23.sqlite';
      await deleteDatabase(path);

      final codec = DashboardPreferenceCodec(migrations: const {});
      final scope = DashboardPreferenceScope(
        productId: 'erp',
        dashboardId: 'overview',
        tenantId: 'tenant-concurrent',
        scope: DashboardPreferenceScopeType.user,
        scopeId: 'user-concurrent',
      );
      var revision = 0;
      SqfliteDatabase openConnection() => SqfliteDatabase(
            path: path,
            singleInstance: false,
            onConfigure: (database) async {
              await database.execute('PRAGMA busy_timeout = 10000');
            },
          );
      SqliteDashboardPreferenceStore storeFor(SqfliteDatabase database) =>
          SqliteDashboardPreferenceStore(
            database: database,
            codec: codec,
            revisionGenerator: () => 'm23-native-${++revision}',
          );

      final firstDatabase = openConnection();
      final secondDatabase = openConnection();
      try {
        await firstDatabase.open();
        await secondDatabase.open();
        final firstStore = storeFor(firstDatabase);
        final secondStore = storeFor(secondDatabase);
        await firstStore.initialize();

        final createResults = await Future.wait([
          firstStore.save(
            scope,
            preference: DashboardLayoutPreference(sectionIds: ['writer-a']),
            expectedRevision: null,
          ),
          secondStore.save(
            scope,
            preference: DashboardLayoutPreference(sectionIds: ['writer-b']),
            expectedRevision: null,
          ),
        ]);
        final createSuccesses =
            createResults.whereType<DashboardPreferenceWriteSuccess>();
        final createConflicts =
            createResults.whereType<DashboardPreferenceWriteConflict>();
        expect(createSuccesses, hasLength(1));
        expect(createConflicts, hasLength(1));

        final initial = await firstStore.load(scope);
        expect(initial, isNotNull);
        expect(createConflicts.single.current?.revision, initial!.revision);

        final leftRead = await firstStore.load(scope);
        final rightRead = await secondStore.load(scope);
        final updateResults = await Future.wait([
          firstStore.save(
            scope,
            preference: DashboardLayoutPreference(sectionIds: ['left-update']),
            expectedRevision: leftRead!.revision,
          ),
          secondStore.save(
            scope,
            preference: DashboardLayoutPreference(sectionIds: ['right-update']),
            expectedRevision: rightRead!.revision,
          ),
        ]);
        final updateSuccesses =
            updateResults.whereType<DashboardPreferenceWriteSuccess>();
        final updateConflicts =
            updateResults.whereType<DashboardPreferenceWriteConflict>();
        expect(updateSuccesses, hasLength(1));
        expect(updateConflicts, hasLength(1));

        final current = await firstStore.load(scope);
        expect(current, isNotNull);
        expect(updateConflicts.single.current?.revision, current!.revision);
        expect(current.preference.sectionIds, hasLength(1));
        expect(
          ['left-update', 'right-update'],
          contains(current.preference.sectionIds.single),
        );
        expect(
          updateConflicts.single.current?.preference.sectionIds,
          current.preference.sectionIds,
        );
      } finally {
        await firstDatabase.close();
        await secondDatabase.close();
        await deleteDatabase(path);
      }
    },
  );
}
