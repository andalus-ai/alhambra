import 'dart:convert';

import 'package:alhambra_data/alhambra_data.dart';

import 'sqlite3_database.dart';

const _kTable = 'local_records';
const _kMigrationTable = 'alhambra_data_schema_migrations';
const _kScopeMigration = 'local_records_scope_v2';

/// SQLite-backed local record store.
///
/// The persisted organization key is tagged and encoded: global records use
/// `g:`, while tenant records use `t:` followed by the UTF-8 bytes encoded
/// as hexadecimal. This keeps every possible tenant ID distinct from the
/// context-free scope.
///
/// Table composite primary key: `(org_id, resource_type, resource_id)`.
final class Sqlite3LocalRecordStore {
  final Sqlite3Database _db;

  Sqlite3LocalRecordStore(this._db);

  /// Creates the table and migrates the legacy untagged organization key.
  ///
  /// Legacy `_` rows are interpreted as context-free because that was the
  /// previous reader's interpretation. Older databases cannot distinguish a
  /// real tenant named `_` from a context-free row; that ambiguity predates
  /// this migration and cannot be reconstructed automatically.
  Future<void> init() async {
    await _db.transaction((tx) async {
      await tx.execute('''
        CREATE TABLE IF NOT EXISTS $_kTable (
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
      await tx.execute('''
        CREATE TABLE IF NOT EXISTS $_kMigrationTable (
          migration_id TEXT PRIMARY KEY NOT NULL,
          applied_at TEXT NOT NULL
        )
      ''');
      final applied = await tx.query(
        'SELECT migration_id FROM $_kMigrationTable WHERE migration_id = :id',
        parameters: {'id': _kScopeMigration},
      );
      if (applied.isEmpty) {
        await tx.execute('''
          UPDATE $_kTable
          SET org_id = CASE
            WHEN org_id = '_' THEN 'g:'
            ELSE 't:' || hex(CAST(org_id AS BLOB))
          END
        ''');
        await tx.execute(
          'INSERT INTO $_kMigrationTable (migration_id, applied_at) '
          'VALUES (:id, :at)',
          parameters: {
            'id': _kScopeMigration,
            'at': DateTime.now().toUtc().toIso8601String(),
          },
        );
      }
    });
  }

  Future<void> save(LocalRecord record) async {
    await _db.execute(
      '''
      INSERT OR REPLACE INTO $_kTable
        (org_id, resource_type, resource_id, version, etag,
         updated_at, server_updated_at, state, deleted, payload)
      VALUES
        (:org, :rt, :ri, :v, :etag, :ua, :sua, :st, :del, :pl)
      ''',
      parameters: {
        'org': _encodeOrganizationId(record.organizationId),
        'rt': record.resourceType,
        'ri': record.resourceId,
        'v': record.version,
        'etag': record.etag,
        'ua': record.updatedAt.toIso8601String(),
        'sua': record.serverUpdatedAt?.toIso8601String(),
        'st': record.state.name,
        'del': record.deleted ? 1 : 0,
        'pl': record.payload.isNotEmpty ? jsonEncode(record.payload) : null,
      },
    );
  }

  Future<LocalRecord?> get({
    required String resourceType,
    required String resourceId,
    String? organizationId,
  }) async {
    final rows = await _db.query(
      'SELECT * FROM $_kTable WHERE org_id = :org AND resource_type = :rt AND resource_id = :ri',
      parameters: {
        'org': _encodeOrganizationId(organizationId),
        'rt': resourceType,
        'ri': resourceId,
      },
    );
    if (rows.isEmpty) return null;
    return _fromRow(rows.first);
  }

  Future<List<LocalRecord>> listForOrg(String organizationId) async {
    final rows = await _db.query(
      'SELECT * FROM $_kTable WHERE org_id = :org AND deleted = 0',
      parameters: {'org': _encodeOrganizationId(organizationId)},
    );
    return rows.map(_fromRow).toList();
  }

  /// Lists pending records for exactly one organization.
  Future<List<LocalRecord>> pendingSyncRecordsForOrg(
    String organizationId,
  ) async {
    final rows = await _db.query(
      "SELECT * FROM $_kTable WHERE org_id = :org AND state = 'pendingSync'",
      parameters: {'org': _encodeOrganizationId(organizationId)},
    );
    return rows.map(_fromRow).toList();
  }

  /// Lists pending records across all scopes.
  ///
  /// This is an intentionally unscoped coordinator API. Tenant-facing
  /// consumers must use [pendingSyncRecordsForOrg] instead.
  Future<List<LocalRecord>> get pendingSyncRecords async {
    final rows = await _db.query(
      "SELECT * FROM $_kTable WHERE state = 'pendingSync'",
    );
    return rows.map(_fromRow).toList();
  }

  Future<void> purge({
    required String resourceType,
    required String resourceId,
    String? organizationId,
  }) async {
    await _db.execute(
      'DELETE FROM $_kTable WHERE org_id = :org AND resource_type = :rt AND resource_id = :ri',
      parameters: {
        'org': _encodeOrganizationId(organizationId),
        'rt': resourceType,
        'ri': resourceId,
      },
    );
  }

  Future<int> get count async {
    final rows = await _db.query('SELECT COUNT(*) as n FROM $_kTable');
    return (rows.first['n'] as int?) ?? 0;
  }

  static String _encodeOrganizationId(String? organizationId) {
    if (organizationId == null) return 'g:';
    final bytes = utf8.encode(organizationId);
    final hex = bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
    return 't:$hex';
  }

  static String? _decodeOrganizationId(String stored) {
    if (stored == 'g:') return null;
    if (!stored.startsWith('t:')) {
      throw FormatException('Unknown local record organization scope: $stored');
    }
    final hex = stored.substring(2);
    if (hex.length.isOdd || !RegExp(r'^[0-9a-fA-F]*$').hasMatch(hex)) {
      throw FormatException('Malformed local record organization scope');
    }
    final bytes = <int>[];
    for (var i = 0; i < hex.length; i += 2) {
      bytes.add(int.parse(hex.substring(i, i + 2), radix: 16));
    }
    return utf8.decode(bytes);
  }

  static LocalRecord _fromRow(Map<String, Object?> row) {
    final payloadStr = row['payload'] as String?;
    final payload = payloadStr != null
        ? (jsonDecode(payloadStr) as Map).cast<String, Object?>()
        : <String, Object?>{};
    final suaStr = row['server_updated_at'] as String?;
    return LocalRecord(
      resourceType: row['resource_type'] as String,
      resourceId: row['resource_id'] as String,
      organizationId: _decodeOrganizationId(row['org_id'] as String),
      version: row['version'] as int?,
      etag: row['etag'] as String?,
      updatedAt: DateTime.parse(row['updated_at'] as String),
      serverUpdatedAt: suaStr != null ? DateTime.parse(suaStr) : null,
      state: SyncRecordState.values.byName(row['state'] as String),
      deleted: (row['deleted'] as int?) == 1,
      payload: payload,
    );
  }
}
