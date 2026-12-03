import 'package:alhambra_plugin_runtime/alhambra_plugin_runtime.dart';
import 'package:postgres/postgres.dart';

import 'postgres_plugin_revocation_access_audit_store.dart';

/// PostgreSQL implementation of the isolated audit archive restore target.
///
/// The supplied pool must connect to a dedicated recovery database, not the
/// live source audit database. The adapter additionally refuses a first
/// restore unless the destination audit/chain tables are empty. The host owns
/// the pool and its lifecycle.
final class PostgresPluginRevocationAccessAuditArchiveRestoreTarget
    implements PluginRevocationAccessAuditArchiveRestoreTarget {
  static const _auditTable = 'alhambra_plugin_revocation_access_audit';
  static const _chainTable = 'alhambra_plugin_revocation_access_audit_chain';
  static const _headTable = 'alhambra_plugin_revocation_access_audit_chain_head';
  static const _progressTable =
      'alhambra_plugin_revocation_access_audit_restore_progress';
  static const _idempotencyTable =
      'alhambra_plugin_revocation_access_audit_restore_idempotency';

  final Pool<dynamic> pool;

  PostgresPluginRevocationAccessAuditArchiveRestoreTarget(this.pool);

  /// Applies the canonical audit schema and creates durable restore metadata.
  ///
  /// Run with the deployment migration role before exposing the target.
  Future<void> migrate() async {
    await PostgresPluginRevocationAccessAuditStore(pool).migrate();
    await pool.runTx((tx) async {
      await tx.execute('''
        CREATE TABLE IF NOT EXISTS $_progressTable (
          manifest_id TEXT PRIMARY KEY,
          manifest_digest TEXT NOT NULL,
          scope_id TEXT NOT NULL,
          package_count INTEGER NOT NULL CHECK (package_count > 0),
          next_package_index INTEGER NOT NULL CHECK (next_package_index >= 0),
          last_applied_sequence BIGINT NOT NULL CHECK (last_applied_sequence >= 0),
          last_applied_head_hash TEXT NOT NULL,
          completed BOOLEAN NOT NULL,
          updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
          CHECK (next_package_index <= package_count),
          CHECK (completed = (next_package_index = package_count))
        )
      ''');
      await tx.execute('''
        CREATE TABLE IF NOT EXISTS $_idempotencyTable (
          idempotency_key TEXT PRIMARY KEY,
          manifest_id TEXT NOT NULL,
          package_digest TEXT NOT NULL,
          package_index INTEGER NOT NULL CHECK (package_index >= 0),
          UNIQUE (manifest_id, package_index)
        )
      ''');
      await tx.execute('''
        CREATE INDEX IF NOT EXISTS idx_alhambra_audit_restore_progress_scope
        ON $_progressTable(scope_id, updated_at DESC)
      ''');
    });
  }

  @override
  Future<void> assertIsolatedDestination({required String scopeId}) async {
    if (scopeId.trim().isEmpty) throw ArgumentError.value(scopeId, 'scopeId');
    await pool.runTx((tx) async {
      await tx.execute(
        'SELECT pg_advisory_xact_lock(hashtextextended($1, 0))',
        parameters: [scopeId],
      );
      final progress = await tx.execute(
        'SELECT 1 FROM $_progressTable WHERE scope_id = $1 LIMIT 1',
        parameters: [scopeId],
      );
      if (progress.isNotEmpty) return;

      final auditRows = await tx.execute(
        'SELECT COUNT(*) AS total FROM $_auditTable WHERE scope_id = $1',
        parameters: [scopeId],
      );
      final chainRows = await tx.execute(
        'SELECT COUNT(*) AS total FROM $_chainTable WHERE scope_id = $1',
        parameters: [scopeId],
      );
      final headRows = await tx.execute(
        'SELECT COUNT(*) AS total FROM $_headTable WHERE scope_id = $1',
        parameters: [scopeId],
      );
      final auditCount = auditRows.first.toColumnMap()['total'] as int;
      final chainCount = chainRows.first.toColumnMap()['total'] as int;
      final headCount = headRows.first.toColumnMap()['total'] as int;
      if (auditCount != 0 || chainCount != 0 || headCount != 0) {
        throw const PluginRevocationAccessAuditArchiveRestoreDeniedException(
          'postgres_destination_not_pristine',
        );
      }
    });
  }

  @override
  Future<PluginRevocationAccessAuditRestoreHead?> readHead({
    required String scopeId,
  }) async {
    final rows = await pool.execute(
      'SELECT sequence_number, head_hash FROM $_headTable WHERE scope_id = $1',
      parameters: [scopeId],
    );
    if (rows.isEmpty) {
      return PluginRevocationAccessAuditRestoreHead(
        scopeId: scopeId,
        sequence: 0,
        headHash: PluginRevocationAccessAuditChainCodec.genesisHash,
      );
    }
    final row = rows.first.toColumnMap();
    return PluginRevocationAccessAuditRestoreHead(
      scopeId: scopeId,
      sequence: row['sequence_number'] as int,
      headHash: row['head_hash'] as String,
    );
  }

  @override
  Future<PluginRevocationAccessAuditRestoreProgress?> readProgress({
    required String manifestId,
  }) async {
    final rows = await pool.execute(
      'SELECT manifest_id, manifest_digest, scope_id, next_package_index, '
      'last_applied_sequence, last_applied_head_hash, completed '
      'FROM $_progressTable WHERE manifest_id = $1',
      parameters: [manifestId],
    );
    if (rows.isEmpty) return null;
    final row = rows.first.toColumnMap();
    return PluginRevocationAccessAuditRestoreProgress(
      manifestId: row['manifest_id'] as String,
      manifestDigest: row['manifest_digest'] as String,
      scopeId: row['scope_id'] as String,
      nextPackageIndex: row['next_package_index'] as int,
      lastAppliedSequence: row['last_applied_sequence'] as int,
      lastAppliedHeadHash: row['last_applied_head_hash'] as String,
      completed: row['completed'] as bool,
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
        expectedPreviousSequence < 0 ||
        package.scopeId != scopeId ||
        package.fromSequence != expectedPreviousSequence + 1 ||
        package.previousHash != expectedPreviousHash ||
        !PluginRevocationAccessAuditArchiveCodec.verify(package).valid) {
      throw ArgumentError('Invalid PostgreSQL audit archive restore package.');
    }

    return pool.runTx((tx) async {
      // Match the append adapter's lock key so normal appends and restores
      // cannot concurrently advance the same scope head.
      await tx.execute(
        'SELECT pg_advisory_xact_lock(hashtextextended($1, 0))',
        parameters: [scopeId],
      );

      final previous = await tx.execute(
        'SELECT manifest_id, package_digest, package_index '
        'FROM $_idempotencyTable WHERE idempotency_key = $1 FOR UPDATE',
        parameters: [idempotencyKey],
      );
      if (previous.isNotEmpty) {
        final row = previous.first.toColumnMap();
        if (row['manifest_id'] != manifestId ||
            row['package_digest'] != package.digest ||
            row['package_index'] != packageIndex) {
          throw StateError('Restore idempotency key conflict.');
        }
        return PluginRevocationAccessAuditRestoreApplyResult.alreadyApplied;
      }

      final progressRows = await tx.execute(
        'SELECT manifest_digest, scope_id, package_count, '
        'next_package_index, completed FROM $_progressTable '
        'WHERE manifest_id = $1 FOR UPDATE',
        parameters: [manifestId],
      );
      final progress = progressRows.isEmpty
          ? null
          : progressRows.first.toColumnMap();
      if (progress != null &&
          (progress['manifest_digest'] != manifestDigest ||
              progress['scope_id'] != scopeId ||
              progress['package_count'] != packageCount ||
              progress['completed'] == true ||
              progress['next_package_index'] != packageIndex)) {
        throw StateError('Restore manifest progress conflict.');
      }
      if (progress == null && packageIndex != 0) {
        throw StateError('First restore package must have index zero.');
      }

      final headRows = await tx.execute(
        'SELECT sequence_number, head_hash FROM $_headTable '
        'WHERE scope_id = $1 FOR UPDATE',
        parameters: [scopeId],
      );
      final actualSequence = headRows.isEmpty
          ? 0
          : headRows.first.toColumnMap()['sequence_number'] as int;
      final actualHash = headRows.isEmpty
          ? PluginRevocationAccessAuditChainCodec.genesisHash
          : headRows.first.toColumnMap()['head_hash'] as String;
      if (actualSequence != expectedPreviousSequence ||
          actualHash != expectedPreviousHash) {
        throw StateError('PostgreSQL restore compare-and-append failed.');
      }

      for (final entry in package.entries) {
        final audit = entry.audit;
        final inserted = await tx.execute(r'''
          INSERT INTO $_auditTable (
            actor_id, scope_id, decision, denial_code, occurred_at,
            resource, page_size, continuation_requested, query_fingerprint
          ) VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9)
          RETURNING audit_id
        ''', parameters: [
          audit.actorId,
          audit.scopeId,
          audit.decision.name,
          audit.denialCode,
          audit.occurredAt.toUtc(),
          audit.resource,
          audit.pageSize,
          audit.continuationRequested,
          audit.queryFingerprint,
        ]);
        final auditId = inserted.first.toColumnMap()['audit_id'] as int;
        final canonicalPayload =
            PluginRevocationAccessAuditChainCodec.canonicalPayload(audit);
        await tx.execute(r'''
          INSERT INTO $_chainTable (
            scope_id, sequence_number, audit_id, previous_hash,
            canonical_payload, entry_hash
          ) VALUES ($1, $2, $3, $4, $5, $6)
        ''', parameters: [
          scopeId,
          entry.sequence,
          auditId,
          entry.previousHash,
          canonicalPayload,
          entry.entryHash,
        ]);
      }

      await tx.execute(r'''
        INSERT INTO $_headTable (scope_id, sequence_number, head_hash)
        VALUES ($1, $2, $3)
        ON CONFLICT (scope_id) DO UPDATE SET
          sequence_number = EXCLUDED.sequence_number,
          head_hash = EXCLUDED.head_hash
      ''', parameters: [scopeId, package.toSequence, package.headHash]);

      await tx.execute(r'''
        INSERT INTO $_idempotencyTable (
          idempotency_key, manifest_id, package_digest, package_index
        ) VALUES ($1, $2, $3, $4)
      ''', parameters: [idempotencyKey, manifestId, package.digest, packageIndex]);

      await tx.execute(r'''
        INSERT INTO $_progressTable (
          manifest_id, manifest_digest, scope_id, package_count,
          next_package_index, last_applied_sequence, last_applied_head_hash,
          completed, updated_at
        ) VALUES ($1, $2, $3, $4, $5, $6, $7, $8, CURRENT_TIMESTAMP)
        ON CONFLICT (manifest_id) DO UPDATE SET
          next_package_index = EXCLUDED.next_package_index,
          last_applied_sequence = EXCLUDED.last_applied_sequence,
          last_applied_head_hash = EXCLUDED.last_applied_head_hash,
          completed = EXCLUDED.completed,
          updated_at = EXCLUDED.updated_at
      ''', parameters: [
        manifestId,
        manifestDigest,
        scopeId,
        packageCount,
        packageIndex + 1,
        package.toSequence,
        package.headHash,
        packageIndex + 1 == packageCount,
      ]);

      return PluginRevocationAccessAuditRestoreApplyResult.applied;
    });
  }
}
