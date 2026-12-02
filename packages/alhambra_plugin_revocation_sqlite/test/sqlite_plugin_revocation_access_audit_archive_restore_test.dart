import 'package:sqlite3/sqlite3.dart' as sq;
import 'package:alhambra_plugin_runtime/alhambra_plugin_runtime.dart';
import 'package:alhambra_plugin_revocation_sqlite/alhambra_plugin_revocation_sqlite.dart';
import 'package:test/test.dart';

void main() {
  group('SqlitePluginRevocationAccessAuditArchiveRestoreTarget', () {
    late sq.Database database;
    late SqlitePluginRevocationAccessAuditArchiveRestoreTarget target;

    setUp(() {
      database = sq.sqlite3.openInMemory();
      target = SqlitePluginRevocationAccessAuditArchiveRestoreTarget(
        database: database,
        destinationAttestation: 'dedicated-test-recovery-database',
      )..migrate();
    });

    tearDown(() => database.dispose());

    test('atomically restores a verified package and persists its cursor', () async {
      final archive = _package();
      await target.assertIsolatedDestination(scopeId: 'scope-a');
      final initial = await target.readHead(scopeId: 'scope-a');
      expect(initial!.sequence, 0);
      expect(initial.headHash, PluginRevocationAccessAuditChainCodec.genesisHash);

      final result = await target.applyPackage(
        manifestId: 'manifest-a',
        manifestDigest: List<String>.filled(64, 'a').join(),
        packageIndex: 0,
        packageCount: 1,
        idempotencyKey: 'manifest-a:package-a:${archive.digest}',
        scopeId: 'scope-a',
        expectedPreviousSequence: 0,
        expectedPreviousHash: PluginRevocationAccessAuditChainCodec.genesisHash,
        package: archive,
      );

      expect(result, PluginRevocationAccessAuditRestoreApplyResult.applied);
      final progress = await target.readProgress(manifestId: 'manifest-a');
      expect(progress!.nextPackageIndex, 1);
      expect(progress.completed, isTrue);
      expect(progress.lastAppliedSequence, 1);
      final head = await target.readHead(scopeId: 'scope-a');
      expect(head!.sequence, 1);
      expect(head.headHash, archive.headHash);

      final store = SqlitePluginRevocationAccessAuditStore(database);
      final verification = await store.verifyAccessAuditChain(scopeId: 'scope-a');
      expect(verification.valid, isTrue);
      expect(verification.entriesVerified, 1);
    });

    test('same idempotency key and digest is a no-op', () async {
      final archive = _package();
      final first = await _apply(target, archive);
      final replay = await _apply(target, archive);
      expect(first, PluginRevocationAccessAuditRestoreApplyResult.applied);
      expect(replay, PluginRevocationAccessAuditRestoreApplyResult.alreadyApplied);
      expect(database.select(
        'SELECT COUNT(*) AS total FROM alhambra_plugin_revocation_access_audit',
      ).single['total'], 1);
    });

    test('rejects non-pristine destination and compare-and-append mismatch', () async {
      final archive = _package();
      await SqlitePluginRevocationAccessAuditStore(database).append(
        PluginRevocationOperationsAccessAudit(
          actorId: 'existing',
          scopeId: 'another-scope',
          decision: PluginRevocationOperationsAccessDecision.allowed,
          occurredAt: DateTime.utc(2026, 1, 1),
        ),
      );
      await expectLater(
        target.assertIsolatedDestination(scopeId: 'scope-a'),
        throwsA(isA<PluginRevocationAccessAuditArchiveRestoreDeniedException>()),
      );
      await expectLater(
        target.applyPackage(
          manifestId: 'manifest-a',
          manifestDigest: List<String>.filled(64, 'a').join(),
          packageIndex: 0,
          packageCount: 1,
          idempotencyKey: 'key-a',
          scopeId: 'scope-a',
          expectedPreviousSequence: 7,
          expectedPreviousHash: List<String>.filled(64, 'b').join(),
          package: archive,
        ),
        throwsA(isA<StateError>()),
      );
      expect(database.select(
        'SELECT COUNT(*) AS total FROM alhambra_plugin_revocation_access_audit '
        "WHERE scope_id = 'scope-a'",
      ).single['total'], 0);
    });
  });
}

Future<PluginRevocationAccessAuditRestoreApplyResult> _apply(
  SqlitePluginRevocationAccessAuditArchiveRestoreTarget target,
  PluginRevocationAccessAuditArchivePackage archive,
) => target.applyPackage(
  manifestId: 'manifest-a',
  manifestDigest: List<String>.filled(64, 'a').join(),
  packageIndex: 0,
  packageCount: 1,
  idempotencyKey: 'manifest-a:package-a:${archive.digest}',
  scopeId: 'scope-a',
  expectedPreviousSequence: 0,
  expectedPreviousHash: PluginRevocationAccessAuditChainCodec.genesisHash,
  package: archive,
);

PluginRevocationAccessAuditArchivePackage _package() {
  final audit = PluginRevocationOperationsAccessAudit(
    actorId: 'archive-operator',
    scopeId: 'scope-a',
    decision: PluginRevocationOperationsAccessDecision.allowed,
    occurredAt: DateTime.utc(2026, 1, 1),
    resource: 'audit.read',
  );
  final previous = PluginRevocationAccessAuditChainCodec.genesisHash;
  final entryHash = PluginRevocationAccessAuditChainCodec.hash(
    previousHash: previous,
    canonicalPayload: PluginRevocationAccessAuditChainCodec.canonicalPayload(audit),
  );
  final entry = PluginRevocationAccessAuditArchiveEntry(
    sequence: 1,
    previousHash: previous,
    entryHash: entryHash,
    audit: audit,
  );
  final provisional = PluginRevocationAccessAuditArchivePackage(
    packageId: 'package-a',
    scopeId: 'scope-a',
    fromSequence: 1,
    toSequence: 1,
    previousHash: previous,
    headHash: entryHash,
    createdAt: DateTime.utc(2026, 2, 1),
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
