import 'package:alhambra_data_sqflite/alhambra_data_sqflite.dart';
import 'package:alhambra_plugin_host/alhambra_plugin_host.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:sqflite/sqflite.dart' show deleteDatabase, getDatabasesPath;

/// The runner launches this test in two independent app processes:
/// write commits the preference; verify runs only after the runner force-stops
/// the first process and relaunches the same installed application.
const _phase = String.fromEnvironment('M21_PHASE');

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const databaseName = 'alhambra_dashboard_preferences_m21.sqlite';
  const expectedSections = ['sales', 'orders', 'inventory'];
  const expectedRevision = 'm21-process-restart-committed-revision';

  final codec = DashboardPreferenceCodec(migrations: const {});
  DashboardPreferenceScope scope() => const DashboardPreferenceScope(
        productId: 'erp',
        dashboardId: 'overview',
        tenantId: 'tenant-process-restart',
        scope: DashboardPreferenceScopeType.user,
        scopeId: 'user-process-restart',
      );

  testWidgets('M21 writes a committed preference before process termination',
      (tester) async {
    if (_phase != 'write') return;

    final directory = await getDatabasesPath();
    final path = '$directory/$databaseName';
    await deleteDatabase(path);

    final database = SqfliteDatabase(path: path);
    try {
      await database.open();
      final store = SqliteDashboardPreferenceStore(
        database: database,
        codec: codec,
        revisionGenerator: () => expectedRevision,
      );
      await store.initialize();

      final result = await store.save(
        scope(),
        preference: DashboardLayoutPreference(sectionIds: expectedSections),
        expectedRevision: null,
      );
      expect(result, isA<DashboardPreferenceWriteSuccess>());
      final saved = (result as DashboardPreferenceWriteSuccess).snapshot;
      expect(saved.revision, expectedRevision);
      expect(saved.preference.sectionIds, expectedSections);
    } finally {
      await database.close();
    }
  });

  testWidgets('M21 recovers committed preference after process restart',
      (tester) async {
    if (_phase != 'verify') return;

    final directory = await getDatabasesPath();
    final path = '$directory/$databaseName';
    final database = SqfliteDatabase(path: path);
    try {
      await database.open();
      final store = SqliteDashboardPreferenceStore(
        database: database,
        codec: codec,
      );

      final recovered = await store.load(scope());
      expect(recovered, isNotNull);
      expect(recovered!.revision, expectedRevision);
      expect(recovered.preference.sectionIds, expectedSections);
    } finally {
      await database.close();
    }
  });
}
