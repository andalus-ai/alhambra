import 'package:sqlite3/sqlite3.dart' as sq;
import 'package:alhambra_plugin_runtime/alhambra_plugin_runtime.dart';

/// SQLite implementation of the isolated archive-restore target.
///
/// The caller MUST open [database] as a dedicated recovery database, separate
/// from the live audit database. [destinationAttestation] is an explicit
/// host-side assertion of that separation; it is not a substitute for OS/file
/// access controls. This adapter only accepts a pristine, genesis-based
/// destination and therefore supports full-chain restores beginning at 1.
final class SqlitePluginRevocationAccessAuditArchiveRestoreTarget
    implements PluginRevocationAccessAuditArchiveRestoreTarget {
  static const _auditTable = 'alhambra_plugin_revocation_access_audit';
  static const _chainTable = 'alhambra_plugin_revocation_access_audit_chain';
  static const _headTable = 'alhambra_plugin_revocation_access_audit_chain_head';
  static const _progressTable =
      'alhambra_plugin_revocation_access_audit_restore_progress';
  static const _idempotencyTable =
      'alhambra_plugin_revocation_access_audit_restore_idempotency';

  final sq.Database database;
  final String destinationAttestation;

  SqlitePluginRevocationAccessAuditArchiveRestoreTarget({
    required this.database,
    required this.destinationAttestation,
  }) {
    if (destinationAttestation.trim().isEmpty) {
      throw ArgumentError.value(
        destinationAttestation,
        'destinationAttestation',
        'A host isolation attestation is required.',
      );
    }
  }

  /// Creates restore metadata tables. Existing audit tables are not rewritten.
  void migrate() {
    // Reuse the canonical audit schema and its one-time legacy backfill.
    SqlitePluginRevocationAccessAuditStore(database).migrate();
    database.execute('''
      CREATE TABLE IF NOT EXISTS $_progressTable (
        manifest_id TEXT PRIMARY KEY,
        manifest_digest TEXT NOT NULL,
        scope_id TEXT NOT NULL,
        next_package_index INTEGER NOT NULL CHECK (next_package_index >= 0),
        last_applied_sequence INTEGER NOT NULL CHECK (last_applied_sequence >= 0),
        last_applied_head_hash TEXT NOT NULL,
        completed INTEGER NOT NULL CHECK (completed IN (0, 1)),
        updated_at TEXT NOT NULL
      )
    ''');
    database.execute('''
      CREATE TABLE IF NOT EXISTS $_idempotencyTable (
        idempotency_key TEXT PRIMARY KEY,
        manifest_id TEXT NOT NULL,
        package_digest TEXT NOT NULL,
        package_index INTEGER NOT NULL,
        UNIQUE (manifest_id, package_index)
      )
    ''');
  }

  @override
  Future<void> assertIsolatedDestination({required String scopeId}) async {
    if (scopeId.trim().isEmpty) throw ArgumentError.value(scopeId, 'scopeId');
    final progress = database.select(
      'SELECT 1 FROM $_progressTable WHERE scope_id = ? LIMIT 1',
      [scopeId],
    );
    if (progress.isNotEmpty) return; // A prior invocation is resumable.
    final auditCount = database.select(
      'SELECT COUNT(*) AS total FROM $_auditTable',
    ).first['total'] as int;
    final chainCount = database.select(
      'SELECT COUNT(*) AS total FROM $_chainTable',
    ).first['total'] as int;
    final headCount = database.select(
      'SELECT COUNT(*) AS total FROM $_headTable',
    ).first['total'] as int;
    if (auditCount != 0 || chainCount != 0 || headCount != 0) {
      throw const PluginRevocationAccessAuditArchiveRestoreDeniedException(
        'sqlite_destination_not_pristine',
      );
    }
  }


  @override
  Future<PluginRevocationAccessAuditRestoreHead?> readHead({
    required String scopeId,
  }) async {
    final rows = database.select(
      'SELECT sequence_number, head_hash FROM $_headTable WHERE scope_id = ?',
      [scopeId],
    );
    if (rows.isEmpty) {
      return PluginRevocationAccessAuditRestoreHead(
        scopeId: scopeId,
        sequence: 0,
        headHash: PluginRevocationAccessAuditChainCodec.genesisHash,
      );
    }
    return PluginRevocationAccessAuditRestoreHead(
      scopeId: scopeId,
      sequence: rows.first['sequence_number']! as int,
      headHash: rows.first['head_hash']! as String,
    );
  }

  @override
  Future<PluginRevocationAccessAuditRestoreProgress?> readProgress({
    required String manifestId,
  }) async {
    final rows = database.select(
      'SELECT manifest_id, manifest_digest, scope_id, next_package_index, '
      'last_applied_sequence, last_applied_head_hash, completed '
      'FROM $_progressTable WHERE manifest_id = ?',
      [manifestId],
    );
    if (rows.isEmpty) return null;
    final row = rows.first;
    return PluginRevocationAccessAuditRestoreProgress(
      manifestId: row['manifest_id']! as String,
      manifestDigest: row['manifest_digest']! as String,
      scopeId: row['scope_id']! as String,
      nextPackageIndex: row['next_package_index']! as int,
      lastAppliedSequence: row['last_applied_sequence']! as int,
      lastAppliedHeadHash: row['last_applied_head_hash']! as String,
      completed: row['completed']! as int == 1,
    );
  }

  @override
  Future<PluginRevocationAccessAuditRestoreApplyResult> applyPackage({
    required String manifestId,
    required String manifestDigest,
    required int packageIndex,
    required int packageCount,
    required String idempotencyKey,
    required String scopeId,
    required int expectedPreviousSequence,
    required String expectedPreviousHash,
    required PluginRevocationAccessAuditArchivePackage package,
  }) async {
    if (manifestId.trim().isEmpty ||
        manifestDigest.trim().isEmpty ||
        idempotencyKey.trim().isEmpty ||
        scopeId.trim().isEmpty ||
        packageIndex < 0 ||
        packageCount < 1 ||
        packageIndex >= packageCount ||
        package.scopeId != scopeId ||
        !PluginRevocationAccessAuditArchiveCodec.verify(package).valid) {
      throw ArgumentError('Invalid SQLite audit archive restore package.');
    }

    database.execute('BEGIN IMMEDIATE');
    try {
      final previousImport = database.select(
        'SELECT manifest_id, package_digest FROM $_idempotencyTable '
        'WHERE idempotency_key = ?',
        [idempotencyKey],
      );
      if (previousImport.isNotEmpty) {
        final row = previousImport.first;
        if (row['manifest_id'] != manifestId ||
            row['package_digest'] != package.digest) {
          throw StateError('Restore idempotency key conflict.');
        }
        database.execute('COMMIT');
        return PluginRevocationAccessAuditRestoreApplyResult.alreadyApplied;
      }

      final progressRows = database.select(
        'SELECT manifest_digest, scope_id, next_package_index, completed '
        'FROM $_progressTable WHERE manifest_id = ?',
        [manifestId],
      );
      final progress = progressRows.isEmpty ? null : progressRows.first;
      if (progress != null &&
          (progress['manifest_digest'] != manifestDigest ||
              progress['scope_id'] != scopeId ||
              progress['completed'] == 1 ||
              progress['next_package_index'] != packageIndex)) {
        throw StateError('Restore manifest progress conflict.');
      }
      if (progress == null && packageIndex != 0) {
        throw StateError('First restore package must have index zero.');
      }

      final headRows = database.select(
        'SELECT sequence_number, head_hash FROM $_headTable WHERE scope_id = ?',
        [scopeId],
      );
      final actualSequence =
          headRows.isEmpty ? 0 : headRows.first['sequence_number']! as int;
      final actualHash = headRows.isEmpty
          ? PluginRevocationAccessAuditChainCodec.genesisHash
          : headRows.first['head_hash']! as String;
      if (actualSequence != expectedPreviousSequence ||
          actualHash != expectedPreviousHash ||
          package.fromSequence != expectedPreviousSequence + 1 ||
          package.previousHash != expectedPreviousHash) {
        throw StateError('SQLite restore compare-and-append failed.');
      }

      for (final entry in package.entries) {
        final audit = entry.audit;
        database.execute('''
          INSERT INTO $_auditTable (
            actor_id, scope_id, decision, denial_code, occurred_at,
            resource, page_size, continuation_requested, query_fingerprint
          ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
        ''', [
          audit.actorId,
          audit.scopeId,
          audit.decision.name,
          audit.denialCode,
          audit.occurredAt.toUtc().toIso8601String(),
          audit.resource,
          audit.pageSize,
          audit.continuationRequested == null
              ? null
              : (audit.continuationRequested! ? 1 : 0),
          audit.queryFingerprint,
        ]);
        final auditId = database.lastInsertRowId;
        final canonicalPayload =
            PluginRevocationAccessAuditChainCodec.canonicalPayload(audit);
        database.execute('''
          INSERT INTO $_chainTable (
            scope_id, sequence_number, audit_id, previous_hash,
            canonical_payload, entry_hash
          ) VALUES (?, ?, ?, ?, ?, ?)
        ''', [
          scopeId,
          entry.sequence,
          auditId,
          entry.previousHash,
          canonicalPayload,
          entry.entryHash,
        ]);
      }

      database.execute('''
        INSERT INTO $_headTable (scope_id, sequence_number, head_hash)
        VALUES (?, ?, ?)
        ON CONFLICT(scope_id) DO UPDATE SET
          sequence_number = excluded.sequence_number,
          head_hash = excluded.head_hash
      ''', [scopeId, package.toSequence, package.headHash]);

      database.execute('''
        INSERT INTO $_idempotencyTable (
          idempotency_key, manifest_id, package_digest, package_index
        ) VALUES (?, ?, ?, ?)
      ''', [idempotencyKey, manifestId, package.digest, packageIndex]);

      database.execute('''
        INSERT INTO $_progressTable (
          manifest_id, manifest_digest, scope_id, next_package_index,
          last_applied_sequence, last_applied_head_hash, completed, updated_at
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?)
        ON CONFLICT(manifest_id) DO UPDATE SET
          next_package_index = excluded.next_package_index,
          last_applied_sequence = excluded.last_applied_sequence,
          last_applied_head_hash = excluded.last_applied_head_hash,
          completed = excluded.completed,
          updated_at = excluded.updated_at
      ''', [
        manifestId,
        manifestDigest,
        scopeId,
        packageIndex + 1,
        package.toSequence,
        package.headHash,
        packageIndex + 1 == packageCount ? 1 : 0,
        DateTime.now().toUtc().toIso8601String(),
      ]);
      database.execute('COMMIT');
      return PluginRevocationAccessAuditRestoreApplyResult.applied;
    } catch (_) {
      database.execute('ROLLBACK');
      rethrow;
    }
  }
}
