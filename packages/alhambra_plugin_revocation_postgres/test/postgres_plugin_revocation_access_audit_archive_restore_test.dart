import 'dart:io';

import 'package:alhambra_plugin_runtime/alhambra_plugin_runtime.dart';
import 'package:alhambra_plugin_revocation_postgres/alhambra_plugin_revocation_postgres.dart';
import 'package:postgres/postgres.dart';
import 'package:test/test.dart';

final databaseUrl = Platform.environment['ALHAMBRA_TEST_DATABASE_URL'];

void main() {
  final skipReason = databaseUrl == null
      ? 'Set ALHAMBRA_TEST_DATABASE_URL to run PostgreSQL integration tests.'
      : false;

  test('restores an archive package atomically and resumes idempotently',
      () async {
    final pool = Pool.withUrl(databaseUrl!);
    final target = PostgresPluginRevocationAccessAuditArchiveRestoreTarget(pool);
    final store = PostgresPluginRevocationAccessAuditStore(pool);
    await target.migrate();

    final suffix = DateTime.now().microsecondsSinceEpoch.toString();
    final scope = 'archive-restore-$suffix';
    final manifestId = 'restore-manifest-$suffix';
    final archive = _package(scope);

    addTearDown(() async {
      await pool.runTx((tx) async {
        await tx.execute(
          'DELETE FROM alhambra_plugin_revocation_access_audit_restore_idempotency '
          'WHERE manifest_id = $1',
          parameters: [manifestId],
        );
        await tx.execute(
          'DELETE FROM alhambra_plugin_revocation_access_audit_restore_progress '
          'WHERE manifest_id = $1',
          parameters: [manifestId],
        );
        await tx.execute(
          'DELETE FROM alhambra_plugin_revocation_access_audit_chain '
          'WHERE scope_id = $1',
          parameters: [scope],
        );
        await tx.execute(
          'DELETE FROM alhambra_plugin_revocation_access_audit_chain_head '
          'WHERE scope_id = $1',
          parameters: [scope],
        );
        await tx.execute(
          'DELETE FROM alhambra_plugin_revocation_access_audit '
          'WHERE scope_id = $1',
          parameters: [scope],
        );
      });
      await pool.close();
    });

    await target.assertIsolatedDestination(scopeId: scope);
    final initial = await target.readHead(scopeId: scope);
    expect(initial!.sequence, 0);
    expect(initial.headHash, PluginRevocationAccessAuditChainCodec.genesisHash);

    final arguments = {
      'manifestId': manifestId,
      'manifestDigest': List<String>.filled(64, 'a').join(),
      'packageIndex': 0,
      'packageCount': 1,
      'idempotencyKey': '$manifestId:${archive.packageId}:${archive.digest}',
      'scopeId': scope,
      'expectedPreviousSequence': 0,
      'expectedPreviousHash': PluginRevocationAccessAuditChainCodec.genesisHash,
      'package': archive,
    };

    final applied = await _apply(target, arguments);
    expect(applied, PluginRevocationAccessAuditRestoreApplyResult.applied);

    final replay = await _apply(target, arguments);
    expect(replay, PluginRevocationAccessAuditRestoreApplyResult.alreadyApplied);

    final progress = await target.readProgress(manifestId: manifestId);
    expect(progress, isNotNull);
    expect(progress!.nextPackageIndex, 1);
    expect(progress.completed, isTrue);
    expect(progress.lastAppliedSequence, 1);
    expect(progress.lastAppliedHeadHash, archive.headHash);

    final head = await target.readHead(scopeId: scope);
    expect(head!.sequence, 1);
    expect(head.headHash, archive.headHash);

    final verification = await store.verifyAccessAuditChain(scopeId: scope);
    expect(verification.valid, isTrue);
    expect(verification.entriesVerified, 1);

    await expectLater(
      target.applyPackage(
        manifestId: manifestId,
        manifestDigest: List<String>.filled(64, 'b').join(),
        packageIndex: 0,
        packageCount: 1,
        idempotencyKey: 'conflicting-$manifestId',
        scopeId: scope,
        expectedPreviousSequence: 0,
        expectedPreviousHash: PluginRevocationAccessAuditChainCodec.genesisHash,
        package: archive,
      ),
      throwsA(isA<StateError>()),
    );

    await expectLater(
      target.applyPackage(
        manifestId: 'stale-manifest-$suffix',
        manifestDigest: List<String>.filled(64, 'd').join(),
        packageIndex: 0,
        packageCount: 1,
        idempotencyKey: 'stale-key-$suffix',
        scopeId: scope,
        expectedPreviousSequence: 0,
        expectedPreviousHash: PluginRevocationAccessAuditChainCodec.genesisHash,
        package: archive,
      ),
      throwsA(isA<StateError>()),
    );

    final count = await pool.execute(
      'SELECT COUNT(*) AS total FROM alhambra_plugin_revocation_access_audit '
      'WHERE scope_id = $1',
      parameters: [scope],
    );
    expect(count.first.toColumnMap()['total'], 1);
  }, skip: skipReason);
}

Future<PluginRevocationAccessAuditRestoreApplyResult> _apply(
  PostgresPluginRevocationAccessAuditArchiveRestoreTarget target,
  Map<String, Object?> arguments,
) => target.applyPackage(
  manifestId: arguments['manifestId']! as String,
  manifestDigest: arguments['manifestDigest']! as String,
  packageIndex: arguments['packageIndex']! as int,
  packageCount: arguments['packageCount']! as int,
  idempotencyKey: arguments['idempotencyKey']! as String,
  scopeId: arguments['scopeId']! as String,
  expectedPreviousSequence: arguments['expectedPreviousSequence']! as int,
  expectedPreviousHash: arguments['expectedPreviousHash']! as String,
  package: arguments['package']! as PluginRevocationAccessAuditArchivePackage,
);

PluginRevocationAccessAuditArchivePackage _package(String scopeId) {
  final audit = PluginRevocationOperationsAccessAudit(
    actorId: 'archive-restore-integration-test',
    scopeId: scopeId,
    decision: PluginRevocationOperationsAccessDecision.allowed,
    occurredAt: DateTime.utc(2026, 12, 3, 3),
    resource: 'audit.restore',
  );
  final previousHash = PluginRevocationAccessAuditChainCodec.genesisHash;
  final entryHash = PluginRevocationAccessAuditChainCodec.hash(
    previousHash: previousHash,
    canonicalPayload: PluginRevocationAccessAuditChainCodec.canonicalPayload(audit),
  );
  final entry = PluginRevocationAccessAuditArchiveEntry(
    sequence: 1,
    previousHash: previousHash,
    entryHash: entryHash,
    audit: audit,
  );
  final provisional = PluginRevocationAccessAuditArchivePackage(
    packageId: 'package-$scopeId',
    scopeId: scopeId,
    fromSequence: 1,
    toSequence: 1,
    previousHash: previousHash,
    headHash: entryHash,
    createdAt: DateTime.utc(2026, 12, 3, 3, 1),
    checkpointDigest: List<String>.filled(64, 'c').join(),
    entries: [entry],
    digest: List<String>.filled(64, '0').join(),
  );
  return PluginRevocationAccessAuditArchivePackage(
    packageId: provisional.packageId,
    scopeId: provisional.scopeId,
    fromSequence: provisional.fromSequence,
    toSequence: provisional.toSequence,
    previousHash: provisional.previousHash,
    headHash: provisional.headHash,
    createdAt: provisional.createdAt,
    checkpointDigest: provisional.checkpointDigest,
    entries: provisional.entries,
    digest: PluginRevocationAccessAuditArchiveCodec.calculateDigest(provisional),
  );
}
