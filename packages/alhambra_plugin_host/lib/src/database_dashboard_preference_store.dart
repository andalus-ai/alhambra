import 'dart:math';

import 'package:alhambra_data/alhambra_data.dart';

import 'dashboard_preferences.dart';

const _tableName = 'alhambra_dashboard_preferences';

/// SQL-backed [DashboardPreferenceStore].
///
/// The supplied [Database] must provide real transactional isolation and
/// durable commits. This adapter uses a conditional write and verifies its
/// generated revision before reporting success. In-memory database mocks do
/// not establish crash durability or cross-process guarantees.
final class DatabaseDashboardPreferenceStore
    implements DashboardPreferenceStore {
  DatabaseDashboardPreferenceStore({
    required Database database,
    required DashboardPreferenceCodec codec,
    String Function()? revisionGenerator,
  })  : _database = database,
        _codec = codec,
        _revisionGenerator = revisionGenerator ?? _generateRevision;

  final Database _database;
  final DashboardPreferenceCodec _codec;
  final String Function() _revisionGenerator;

  /// Creates the preference table if it does not already exist.
  Future<void> initialize() async {
    await _database.execute('''
      CREATE TABLE IF NOT EXISTS $_tableName (
        product_id TEXT NOT NULL,
        dashboard_id TEXT NOT NULL,
        tenant_id TEXT NOT NULL,
        scope_type TEXT NOT NULL,
        scope_id TEXT NOT NULL,
        payload TEXT NOT NULL,
        schema_version INTEGER NOT NULL,
        revision TEXT NOT NULL,
        PRIMARY KEY (
          product_id,
          dashboard_id,
          tenant_id,
          scope_type,
          scope_id
        )
      )
    ''');
  }

  @override
  Future<DashboardPreferenceSnapshot?> load(
    DashboardPreferenceScope scope,
  ) async {
    final rows = await _database.query(
      'SELECT payload, schema_version, revision FROM $_tableName '
      'WHERE product_id = :productId AND dashboard_id = :dashboardId '
      'AND tenant_id = :tenantId AND scope_type = :scopeType '
      'AND scope_id = :scopeId',
      parameters: _scopeParameters(scope),
    );
    if (rows.isEmpty) return null;
    return _snapshotFromRow(rows.single);
  }

  @override
  Future<DashboardPreferenceWriteResult> save(
    DashboardPreferenceScope scope, {
    required DashboardLayoutPreference preference,
    required String? expectedRevision,
  }) {
    final revision = _revisionGenerator();
    if (revision.trim().isEmpty) {
      throw StateError('Revision generator returned an empty revision.');
    }
    final payload = _codec.encode(preference);
    final parameters = <String, Object?>{
      ..._scopeParameters(scope),
      'payload': payload,
      'schemaVersion': _codec.currentSchemaVersion,
      'revision': revision,
    };

    return _database.transaction((tx) async {
      if (expectedRevision == null) {
        await tx.execute(
          'INSERT OR IGNORE INTO $_tableName '
          '(product_id, dashboard_id, tenant_id, scope_type, scope_id, '
          'payload, schema_version, revision) '
          'VALUES (:productId, :dashboardId, :tenantId, :scopeType, '
          ':scopeId, :payload, :schemaVersion, :revision)',
          parameters: parameters,
        );
      } else {
        await tx.execute(
          'UPDATE $_tableName SET payload = :payload, '
          'schema_version = :schemaVersion, revision = :revision '
          'WHERE product_id = :productId AND dashboard_id = :dashboardId '
          'AND tenant_id = :tenantId AND scope_type = :scopeType '
          'AND scope_id = :scopeId AND revision = :expectedRevision',
          parameters: {
            ...parameters,
            'expectedRevision': expectedRevision,
          },
        );
      }

      final rows = await tx.query(
        'SELECT payload, schema_version, revision FROM $_tableName '
        'WHERE product_id = :productId AND dashboard_id = :dashboardId '
        'AND tenant_id = :tenantId AND scope_type = :scopeType '
        'AND scope_id = :scopeId',
        parameters: _scopeParameters(scope),
      );
      final current = rows.isEmpty ? null : _snapshotFromRow(rows.single);
      if (current?.revision == revision) {
        return DashboardPreferenceWriteSuccess(current!);
      }
      return DashboardPreferenceWriteConflict(current);
    });
  }

  Map<String, Object?> _scopeParameters(DashboardPreferenceScope scope) => {
        'productId': scope.productId,
        'dashboardId': scope.dashboardId,
        'tenantId': scope.tenantId,
        'scopeType': scope.scope.name,
        'scopeId': scope.scopeId,
      };

  DashboardPreferenceSnapshot _snapshotFromRow(
    Map<String, Object?> row,
  ) =>
      DashboardPreferenceSnapshot(
        preference: _codec.decode(row['payload'] as String),
        revision: row['revision'] as String,
        schemaVersion: row['schema_version'] as int,
      );

  static String _generateRevision() {
    final random = Random.secure();
    final bytes = List<int>.generate(24, (_) => random.nextInt(256));
    return bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
  }
}
