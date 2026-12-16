import 'package:alhambra_data/alhambra_data.dart';
import 'package:alhambra_data_sqflite/alhambra_data_sqflite.dart';
import 'package:alhambra_plugin_host/alhambra_plugin_host.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:sqflite/sqflite.dart' show deleteDatabase, getDatabasesPath;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'native interrupted preference write rolls back completely',
    (tester) async {
      final directory = await getDatabasesPath();
      final path = '$directory/alhambra_dashboard_preferences_m22.sqlite';
      await deleteDatabase(path);

      final codec = DashboardPreferenceCodec(migrations: const {});
      final scope = DashboardPreferenceScope(
        productId: 'erp',
        dashboardId: 'overview',
        tenantId: 'tenant-interrupted-write',
        scope: DashboardPreferenceScopeType.user,
        scopeId: 'user-interrupted-write',
      );

      var database = SqfliteDatabase(path: path);
      try {
        await database.open();
        final initializer = SqliteDashboardPreferenceStore(
          database: database,
          codec: codec,
          revisionGenerator: () => 'm22-initializer-revision',
        );
        await initializer.initialize();

        final failingStore = SqliteDashboardPreferenceStore(
          database: _FailAfterFirstMutationDatabase(database),
          codec: codec,
          revisionGenerator: () => 'm22-failed-revision',
        );

        await expectLater(
          failingStore.save(
            scope,
            preference: DashboardLayoutPreference(
              sectionIds: ['partially-written'],
            ),
            expectedRevision: null,
          ),
          throwsA(isA<StateError>()),
        );

        // The insert was executed inside the transaction before the injected
        // failure. It must not be visible after rollback.
        expect(await initializer.load(scope), isNull);

        await database.close();
        database = SqfliteDatabase(path: path);
        await database.open();
        final reopenedStore = SqliteDashboardPreferenceStore(
          database: database,
          codec: codec,
          revisionGenerator: () => 'm22-recovery-revision',
        );

        expect(await reopenedStore.load(scope), isNull);

        // The connection and table remain usable after the failed transaction.
        final recoveredWrite = await reopenedStore.save(
          scope,
          preference: DashboardLayoutPreference(
            sectionIds: ['complete-after-recovery'],
          ),
          expectedRevision: null,
        );
        expect(recoveredWrite, isA<DashboardPreferenceWriteSuccess>());
        expect(
          (await reopenedStore.load(scope))!.preference.sectionIds,
          ['complete-after-recovery'],
        );
      } finally {
        await database.close();
        await deleteDatabase(path);
      }
    },
  );
}

/// Delegates to the real native database but injects a failure after the first
/// successful mutation inside a transaction. The adapter must roll that
/// mutation back when the callback throws.
final class _FailAfterFirstMutationDatabase implements Database {
  _FailAfterFirstMutationDatabase(this._delegate);

  final Database _delegate;

  @override
  Future<void> open() => _delegate.open();

  @override
  Future<void> close() => _delegate.close();

  @override
  Future<List<Map<String, Object?>>> query(
    String query, {
    Map<String, Object?> parameters = const {},
  }) =>
      _delegate.query(query, parameters: parameters);

  @override
  Future<void> execute(
    String query, {
    Map<String, Object?> parameters = const {},
  }) =>
      _delegate.execute(query, parameters: parameters);

  @override
  Future<T> transaction<T>(
    Future<T> Function(DatabaseTransaction tx) action,
  ) =>
      _delegate.transaction((tx) async {
        return action(_FailAfterFirstMutationTransaction(tx));
      });
}

final class _FailAfterFirstMutationTransaction
    implements DatabaseTransaction {
  _FailAfterFirstMutationTransaction(this._delegate);

  final DatabaseTransaction _delegate;
  bool _hasFailed = false;

  @override
  Future<List<Map<String, Object?>>> query(
    String query, {
    Map<String, Object?> parameters = const {},
  }) =>
      _delegate.query(query, parameters: parameters);

  @override
  Future<void> execute(
    String query, {
    Map<String, Object?> parameters = const {},
  }) async {
    await _delegate.execute(query, parameters: parameters);
    if (!_hasFailed) {
      _hasFailed = true;
      throw StateError('M22 injected failure after successful SQL mutation.');
    }
  }
}
