import 'package:alhambra_plugin_runtime/alhambra_plugin_runtime.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final principal = PluginRevocationOperationsPrincipal(actorId: 'restore-operator');

  test('dry-run verifies the archive and isolated target without writing', () async {
    final target = _RestoreTarget();
    final service = _service(target);
    final set = _archiveSet();

    final plan = await service.dryRun(principal: principal, archiveSet: set);

    expect(plan.packageCount, 2);
    expect(plan.entryCount, 2);
    expect(plan.fromSequence, 1);
    expect(plan.toSequence, 2);
    expect(plan.nextPackageIndex, 0);
    expect(plan.targetSequence, 0);
    expect(target.applyCalls, 0);
  });

  test('restores packages and replay is idempotent', () async {
    final target = _RestoreTarget();
    final service = _service(target);
    final set = _archiveSet();

    final result = await service.restore(principal: principal, archiveSet: set);
    expect(result.completed, isTrue);
    expect(result.packagesApplied, 2);
    expect(result.packagesAlreadyApplied, 0);
    expect(target.head.sequence, 2);
    expect(target.head.headHash, set.packages.last.headHash);
    expect(target.progress!.completed, isTrue);

    final replay = await service.restore(principal: principal, archiveSet: set);
    expect(replay.completed, isTrue);
    expect(replay.packagesApplied, 0);
    expect(target.applyCalls, 2);
  });

  test('resumes after an interrupted package import', () async {
    final target = _RestoreTarget()..failOnceAtPackageIndex = 1;
    final service = _service(target);
    final set = _archiveSet();

    await expectLater(
      service.restore(principal: principal, archiveSet: set),
      throwsA(isA<StateError>()),
    );
    expect(target.head.sequence, 1);
    expect(target.progress!.nextPackageIndex, 1);
    expect(target.progress!.completed, isFalse);

    final resumed = await service.restore(principal: principal, archiveSet: set);
    expect(resumed.completed, isTrue);
    expect(resumed.packagesApplied, 1);
    expect(target.head.sequence, 2);
    expect(target.applyCalls, 3);
  });

  test('rejects untrusted checkpoints, denied authorization, and non-isolated targets', () async {
    final set = _archiveSet();
    await expectLater(
      _service(_RestoreTarget(), checkpointTrusted: false)
          .dryRun(principal: principal, archiveSet: set),
      throwsA(isA<PluginRevocationAccessAuditArchiveRestoreDeniedException>()),
    );
    await expectLater(
      _service(_RestoreTarget(), allowed: false)
          .dryRun(principal: principal, archiveSet: set),
      throwsA(isA<PluginRevocationAccessAuditArchiveRestoreDeniedException>()),
    );
    await expectLater(
      _service(_RestoreTarget()..isolated = false)
          .dryRun(principal: principal, archiveSet: set),
      throwsA(isA<PluginRevocationAccessAuditArchiveRestoreDeniedException>()),
    );
  });

  test('rejects a target with a mismatched anchor', () async {
    final target = _RestoreTarget()
      ..head = PluginRevocationAccessAuditRestoreHead(
        scopeId: 'scope-a', sequence: 0, headHash: _hash('wrong'),
      );
    await expectLater(
      _service(target).dryRun(principal: principal, archiveSet: _archiveSet()),
      throwsA(isA<PluginRevocationAccessAuditArchiveRestoreDeniedException>()),
    );
  });

  test('rejects a changed manifest reusing an existing import ID', () async {
    final target = _RestoreTarget()..failOnceAtPackageIndex = 1;
    final service = _service(target);
    final original = _archiveSet();
    await expectLater(
      service.restore(principal: principal, archiveSet: original),
      throwsA(isA<StateError>()),
    );
    expect(target.progress!.nextPackageIndex, 1);

    final changedPackages = original.packages
        .map((package) => _repackage(package, 'changed-${package.packageId}'))
        .toList(growable: false);
    final changed = PluginRevocationAccessAuditArchiveSet(
      manifestId: original.manifestId,
      scopeId: original.scopeId,
      packages: changedPackages,
    );
    await expectLater(
      service.dryRun(principal: principal, archiveSet: changed),
      throwsA(isA<PluginRevocationAccessAuditArchiveRestoreDeniedException>()),
    );
  });
}

PluginRevocationAccessAuditArchiveRestoreService _service(
  _RestoreTarget target, {
  bool checkpointTrusted = true,
  bool allowed = true,
}) => PluginRevocationAccessAuditArchiveRestoreService(
  target: target,
  checkpointEvidenceVerifier: _CheckpointEvidence(checkpointTrusted),
  authorizer: _RestoreAuthorizer(allowed),
);

PluginRevocationAccessAuditArchiveSet _archiveSet({String manifestId = 'manifest-a'}) {
  final first = _entry(1, PluginRevocationAccessAuditChainCodec.genesisHash);
  final second = _entry(2, first.entryHash);
  return PluginRevocationAccessAuditArchiveSet(
    manifestId: manifestId,
    scopeId: 'scope-a',
    packages: [
      _package('package-1', first, _hash('checkpoint-1')),
      _package('package-2', second, _hash('checkpoint-2')),
    ],
  );
}

PluginRevocationAccessAuditArchiveEntry _entry(int sequence, String previous) {
  final audit = PluginRevocationOperationsAccessAudit(
    actorId: 'operator-$sequence',
    scopeId: 'scope-a',
    decision: PluginRevocationOperationsAccessDecision.allowed,
    occurredAt: DateTime.utc(2026, 1, sequence),
    resource: 'audit.read',
  );
  final entryHash = PluginRevocationAccessAuditChainCodec.hash(
    previousHash: previous,
    canonicalPayload: PluginRevocationAccessAuditChainCodec.canonicalPayload(audit),
  );
  return PluginRevocationAccessAuditArchiveEntry(
    sequence: sequence, previousHash: previous, entryHash: entryHash, audit: audit,
  );
}

PluginRevocationAccessAuditArchivePackage _package(
  String id, PluginRevocationAccessAuditArchiveEntry entry, String checkpointDigest,
) {
  final provisional = PluginRevocationAccessAuditArchivePackage(
    packageId: id, scopeId: 'scope-a',
    fromSequence: entry.sequence, toSequence: entry.sequence,
    previousHash: entry.previousHash, headHash: entry.entryHash,
    createdAt: DateTime.utc(2026, 11, 28),
    checkpointDigest: checkpointDigest, entries: [entry],
    digest: List<String>.filled(64, '0').join(),
  );
  return PluginRevocationAccessAuditArchivePackage(
    packageId: id, scopeId: 'scope-a',
    fromSequence: entry.sequence, toSequence: entry.sequence,
    previousHash: entry.previousHash, headHash: entry.entryHash,
    createdAt: DateTime.utc(2026, 11, 28),
    checkpointDigest: checkpointDigest, entries: [entry],
    digest: PluginRevocationAccessAuditArchiveCodec.calculateDigest(provisional),
  );
}


PluginRevocationAccessAuditArchivePackage _repackage(
  PluginRevocationAccessAuditArchivePackage original, String packageId,
) {
  final provisional = PluginRevocationAccessAuditArchivePackage(
    packageId: packageId, scopeId: original.scopeId,
    fromSequence: original.fromSequence, toSequence: original.toSequence,
    previousHash: original.previousHash, headHash: original.headHash,
    createdAt: original.createdAt,
    checkpointDigest: original.checkpointDigest,
    entries: original.entries,
    digest: List<String>.filled(64, '0').join(),
  );
  return PluginRevocationAccessAuditArchivePackage(
    packageId: packageId, scopeId: original.scopeId,
    fromSequence: original.fromSequence, toSequence: original.toSequence,
    previousHash: original.previousHash, headHash: original.headHash,
    createdAt: original.createdAt,
    checkpointDigest: original.checkpointDigest,
    entries: original.entries,
    digest: PluginRevocationAccessAuditArchiveCodec.calculateDigest(provisional),
  );
}

String _hash(String value) => value.padLeft(64, '0');

final class _RestoreTarget implements PluginRevocationAccessAuditArchiveRestoreTarget {
  PluginRevocationAccessAuditRestoreHead head = PluginRevocationAccessAuditRestoreHead(
    scopeId: 'scope-a',
    sequence: 0,
    headHash: PluginRevocationAccessAuditChainCodec.genesisHash,
  );
  PluginRevocationAccessAuditRestoreProgress? progress;
  final Map<String, String> idempotencyKeys = {};
  bool isolated = true;
  int applyCalls = 0;
  int? failOnceAtPackageIndex;

  @override
  Future<void> assertIsolatedDestination({required String scopeId}) async {
    if (!isolated) {
      throw const PluginRevocationAccessAuditArchiveRestoreDeniedException(
        'destination_not_isolated',
      );
    }
  }

  @override
  Future<PluginRevocationAccessAuditRestoreHead?> readHead({
    required String scopeId,
  }) async => head;

  @override
  Future<PluginRevocationAccessAuditRestoreProgress?> readProgress({
    required String manifestId,
  }) async => progress?.manifestId == manifestId ? progress : null;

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
    applyCalls++;
    final previousDigest = idempotencyKeys[idempotencyKey];
    if (previousDigest != null) {
      if (previousDigest != package.digest) throw StateError('idempotency conflict');
      return PluginRevocationAccessAuditRestoreApplyResult.alreadyApplied;
    }
    if (failOnceAtPackageIndex == packageIndex) {
      failOnceAtPackageIndex = null;
      throw StateError('simulated interrupted import');
    }
    final expectedIndex = progress?.nextPackageIndex ?? 0;
    if (expectedIndex != packageIndex ||
        head.sequence != expectedPreviousSequence ||
        head.headHash != expectedPreviousHash) {
      throw StateError('compare-and-append failed');
    }
    idempotencyKeys[idempotencyKey] = package.digest;
    head = PluginRevocationAccessAuditRestoreHead(
      scopeId: scopeId, sequence: package.toSequence, headHash: package.headHash,
    );
    progress = PluginRevocationAccessAuditRestoreProgress(
      manifestId: manifestId,
      manifestDigest: manifestDigest,
      scopeId: scopeId,
      nextPackageIndex: packageIndex + 1,
      lastAppliedSequence: package.toSequence,
      lastAppliedHeadHash: package.headHash,
      completed: packageIndex + 1 == packageCount,
    );
    return PluginRevocationAccessAuditRestoreApplyResult.applied;
  }
}

final class _CheckpointEvidence
    implements PluginRevocationAccessAuditArchiveCheckpointEvidenceVerifier {
  final bool trusted;
  _CheckpointEvidence(this.trusted);

  @override
  Future<bool> isTrustedCheckpoint({
    required String scopeId,
    required String checkpointDigest,
    required int sequence,
    required String headHash,
  }) async => trusted;
}

final class _RestoreAuthorizer
    implements PluginRevocationAccessAuditArchiveRestoreAuthorizer {
  final bool allowed;
  _RestoreAuthorizer(this.allowed);

  @override
  Future<bool> canRestore({
    required PluginRevocationOperationsPrincipal principal,
    required String scopeId,
    required String manifestId,
    required String manifestDigest,
  }) async => allowed;
}
