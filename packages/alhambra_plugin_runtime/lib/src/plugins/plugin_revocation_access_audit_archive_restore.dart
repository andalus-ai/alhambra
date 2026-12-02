import 'dart:convert';

import 'package:crypto/crypto.dart';

import 'plugin_revocation_access_audit_archive.dart';
import 'plugin_revocation_access_audit_archive_recovery_retention.dart';
import 'plugin_revocation_admin_operations.dart';

/// Current chain head in an isolated restore destination.
final class PluginRevocationAccessAuditRestoreHead {
  final String scopeId;
  final int sequence;
  final String headHash;

  const PluginRevocationAccessAuditRestoreHead({
    required this.scopeId,
    required this.sequence,
    required this.headHash,
  });
}

/// Durable import cursor stored atomically with the target's appended entries.
final class PluginRevocationAccessAuditRestoreProgress {
  final String manifestId;
  final String manifestDigest;
  final String scopeId;
  final int nextPackageIndex;
  final int lastAppliedSequence;
  final String lastAppliedHeadHash;
  final bool completed;

  const PluginRevocationAccessAuditRestoreProgress({
    required this.manifestId,
    required this.manifestDigest,
    required this.scopeId,
    required this.nextPackageIndex,
    required this.lastAppliedSequence,
    required this.lastAppliedHeadHash,
    required this.completed,
  });
}

enum PluginRevocationAccessAuditRestoreApplyResult {
  applied,
  alreadyApplied,
}

/// Host-owned restore target. Implementations MUST point at a new or isolated
/// destination, never the live source audit store.
///
/// applyPackage must atomically append the whole verified package, compare the
/// expected previous head, and persist the import cursor/idempotency key in the
/// same transaction. Replaying the same manifest/package digest must be safe.
abstract interface class PluginRevocationAccessAuditArchiveRestoreTarget {
  Future<void> assertIsolatedDestination({required String scopeId});

  Future<PluginRevocationAccessAuditRestoreHead?> readHead({
    required String scopeId,
  });

  Future<PluginRevocationAccessAuditRestoreProgress?> readProgress({
    required String manifestId,
  });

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
  });
}

abstract interface class PluginRevocationAccessAuditArchiveRestoreAuthorizer {
  Future<bool> canRestore({
    required PluginRevocationOperationsPrincipal principal,
    required String scopeId,
    required String manifestId,
    required String manifestDigest,
  });
}

final class PluginRevocationAccessAuditArchiveRestoreDeniedException
    implements Exception {
  final String reason;
  const PluginRevocationAccessAuditArchiveRestoreDeniedException(this.reason);

  @override
  String toString() => 'Audit archive restore denied: $reason';
}

final class PluginRevocationAccessAuditArchiveRestorePlan {
  final String manifestId;
  final String manifestDigest;
  final String scopeId;
  final int packageCount;
  final int entryCount;
  final int fromSequence;
  final int toSequence;
  final int nextPackageIndex;
  final int targetSequence;
  final String targetHeadHash;
  final bool alreadyCompleted;

  const PluginRevocationAccessAuditArchiveRestorePlan({
    required this.manifestId,
    required this.manifestDigest,
    required this.scopeId,
    required this.packageCount,
    required this.entryCount,
    required this.fromSequence,
    required this.toSequence,
    required this.nextPackageIndex,
    required this.targetSequence,
    required this.targetHeadHash,
    required this.alreadyCompleted,
  });
}

final class PluginRevocationAccessAuditArchiveRestoreResult {
  final PluginRevocationAccessAuditArchiveRestorePlan plan;
  final int packagesApplied;
  final int packagesAlreadyApplied;
  final bool completed;

  const PluginRevocationAccessAuditArchiveRestoreResult({
    required this.plan,
    required this.packagesApplied,
    required this.packagesAlreadyApplied,
    required this.completed,
  });
}

abstract final class PluginRevocationAccessAuditArchiveRestoreCodec {
  static String manifestDigest(PluginRevocationAccessAuditArchiveSet value) {
    final canonical = jsonEncode({
      'formatVersion': 1,
      'manifestId': value.manifestId,
      'scopeId': value.scopeId,
      'packages': value.packages.map((package) => {
        'packageId': package.packageId,
        'digest': package.digest,
        'fromSequence': package.fromSequence,
        'toSequence': package.toSequence,
        'previousHash': package.previousHash,
        'headHash': package.headHash,
        'checkpointDigest': package.checkpointDigest,
      }).toList(growable: false),
    });
    return sha256.convert(utf8.encode(canonical)).toString();
  }
}

/// Verifies a complete archive set and restores it into an isolated target.
///
/// The dry-run path never mutates the target. The execution path revalidates
/// signatures, package digests, target head, authorization, and import progress
/// before every package. Atomic target-side progress makes retries resumable.
final class PluginRevocationAccessAuditArchiveRestoreService {
  final PluginRevocationAccessAuditArchiveRestoreTarget target;
  final PluginRevocationAccessAuditArchiveCheckpointEvidenceVerifier
      checkpointEvidenceVerifier;
  final PluginRevocationAccessAuditArchiveRestoreAuthorizer authorizer;

  PluginRevocationAccessAuditArchiveRestoreService({
    required this.target,
    required this.checkpointEvidenceVerifier,
    required this.authorizer,
  });

  Future<PluginRevocationAccessAuditArchiveRestorePlan> dryRun({
    required PluginRevocationOperationsPrincipal principal,
    required PluginRevocationAccessAuditArchiveSet archiveSet,
  }) => _verifyAndPlan(principal: principal, archiveSet: archiveSet);

  Future<PluginRevocationAccessAuditArchiveRestoreResult> restore({
    required PluginRevocationOperationsPrincipal principal,
    required PluginRevocationAccessAuditArchiveSet archiveSet,
  }) async {
    final plan = await _verifyAndPlan(
      principal: principal,
      archiveSet: archiveSet,
    );
    if (plan.alreadyCompleted) {
      return PluginRevocationAccessAuditArchiveRestoreResult(
        plan: plan,
        packagesApplied: 0,
        packagesAlreadyApplied: 0,
        completed: true,
      );
    }

    var applied = 0;
    var alreadyApplied = 0;
    for (var index = plan.nextPackageIndex;
        index < archiveSet.packages.length;
        index++) {
      // Re-read the cursor and head for each package. This detects concurrent
      // imports and ensures that an interrupted run resumes from durable state.
      final progress = await target.readProgress(
        manifestId: archiveSet.manifestId,
      );
      final expectedIndex = progress?.nextPackageIndex ?? 0;
      if (expectedIndex != index ||
          (progress != null &&
           (progress.manifestId != archiveSet.manifestId ||
            progress.manifestDigest != plan.manifestDigest ||
            progress.scopeId != archiveSet.scopeId ||
            progress.completed))) {
        throw const PluginRevocationAccessAuditArchiveRestoreDeniedException(
          'restore_progress_changed',
        );
      }
      final package = archiveSet.packages[index];
      if (!PluginRevocationAccessAuditArchiveCodec.verify(package).valid) {
        throw const PluginRevocationAccessAuditArchiveRestoreDeniedException(
          'package_changed_during_restore',
        );
      }
      if (!await checkpointEvidenceVerifier.isTrustedCheckpoint(
        scopeId: archiveSet.scopeId,
        checkpointDigest: package.checkpointDigest,
        sequence: package.toSequence,
        headHash: package.headHash,
      )) {
        throw const PluginRevocationAccessAuditArchiveRestoreDeniedException(
          'checkpoint_trust_changed',
        );
      }
      if (!await authorizer.canRestore(
        principal: principal,
        scopeId: archiveSet.scopeId,
        manifestId: archiveSet.manifestId,
        manifestDigest: plan.manifestDigest,
      )) {
        throw const PluginRevocationAccessAuditArchiveRestoreDeniedException(
          'authorization_revoked',
        );
      }
      final head = await target.readHead(scopeId: archiveSet.scopeId);
      final expectedSequence = package.fromSequence - 1;
      if (head == null ||
          head.scopeId != archiveSet.scopeId ||
          head.sequence != expectedSequence ||
          head.headHash != package.previousHash) {
        throw const PluginRevocationAccessAuditArchiveRestoreDeniedException(
          'target_head_changed',
        );
      }
      final result = await target.applyPackage(
        manifestId: archiveSet.manifestId,
        manifestDigest: plan.manifestDigest,
        packageIndex: index,
        packageCount: archiveSet.packages.length,
        idempotencyKey: '${archiveSet.manifestId}:${package.packageId}:${package.digest}',
        scopeId: archiveSet.scopeId,
        expectedPreviousSequence: expectedSequence,
        expectedPreviousHash: package.previousHash,
        package: package,
      );
      if (result == PluginRevocationAccessAuditRestoreApplyResult.applied) {
        applied++;
      } else {
        alreadyApplied++;
      }
    }

    final finalProgress = await target.readProgress(
      manifestId: archiveSet.manifestId,
    );
    final completed = finalProgress != null &&
        finalProgress.manifestId == archiveSet.manifestId &&
        finalProgress.scopeId == archiveSet.scopeId &&
        finalProgress.manifestDigest == plan.manifestDigest &&
        finalProgress.nextPackageIndex == archiveSet.packages.length &&
        finalProgress.lastAppliedSequence == plan.toSequence &&
        finalProgress.lastAppliedHeadHash == archiveSet.packages.last.headHash &&
        finalProgress.completed;
    if (!completed) {
      throw const PluginRevocationAccessAuditArchiveRestoreDeniedException(
        'restore_completion_not_confirmed',
      );
    }
    return PluginRevocationAccessAuditArchiveRestoreResult(
      plan: plan,
      packagesApplied: applied,
      packagesAlreadyApplied: alreadyApplied,
      completed: true,
    );
  }

  Future<PluginRevocationAccessAuditArchiveRestorePlan> _verifyAndPlan({
    required PluginRevocationOperationsPrincipal principal,
    required PluginRevocationAccessAuditArchiveSet archiveSet,
  }) async {
    final manifestDigest =
        PluginRevocationAccessAuditArchiveRestoreCodec.manifestDigest(archiveSet);
    await target.assertIsolatedDestination(scopeId: archiveSet.scopeId);

    final trusted = <String>{};
    for (final package in archiveSet.packages) {
      final valid = await checkpointEvidenceVerifier.isTrustedCheckpoint(
        scopeId: archiveSet.scopeId,
        checkpointDigest: package.checkpointDigest,
        sequence: package.toSequence,
        headHash: package.headHash,
      );
      if (!valid) {
        throw const PluginRevocationAccessAuditArchiveRestoreDeniedException(
          'checkpoint_not_trusted',
        );
      }
      trusted.add(package.checkpointDigest);
    }
    final verification = PluginRevocationAccessAuditArchiveSetCodec.verify(
      archiveSet,
      verifiedCheckpointDigests: trusted,
    );
    if (!verification.valid) {
      throw PluginRevocationAccessAuditArchiveRestoreDeniedException(
        'archive_${verification.reason}',
      );
    }
    if (!await authorizer.canRestore(
      principal: principal,
      scopeId: archiveSet.scopeId,
      manifestId: archiveSet.manifestId,
      manifestDigest: manifestDigest,
    )) {
      throw const PluginRevocationAccessAuditArchiveRestoreDeniedException(
        'authorization_denied',
      );
    }

    final progress = await target.readProgress(manifestId: archiveSet.manifestId);
    if (progress != null &&
        (progress.manifestId != archiveSet.manifestId ||
         progress.manifestDigest != manifestDigest ||
         progress.scopeId != archiveSet.scopeId ||
         progress.nextPackageIndex < 0 ||
         progress.nextPackageIndex > archiveSet.packages.length ||
         (progress.completed && progress.nextPackageIndex != archiveSet.packages.length) ||
         (!progress.completed && progress.nextPackageIndex == archiveSet.packages.length))) {
      throw const PluginRevocationAccessAuditArchiveRestoreDeniedException(
        'manifest_progress_mismatch',
      );
    }
    final head = await target.readHead(scopeId: archiveSet.scopeId);
    final nextIndex = progress?.nextPackageIndex ?? 0;
    final alreadyCompleted = progress?.completed ?? false;
    if (head == null ||
        head.scopeId != archiveSet.scopeId ||
        (progress == null &&
         (head.sequence != archiveSet.packages.first.fromSequence - 1 ||
          head.headHash != archiveSet.packages.first.previousHash))) {
      throw const PluginRevocationAccessAuditArchiveRestoreDeniedException(
        'target_anchor_mismatch',
      );
    }
    if (progress != null) {
      final expectedSequence = nextIndex == 0
          ? archiveSet.packages.first.fromSequence - 1
          : archiveSet.packages[nextIndex - 1].toSequence;
      final expectedHash = nextIndex == 0
          ? archiveSet.packages.first.previousHash
          : archiveSet.packages[nextIndex - 1].headHash;
      if (head.sequence != expectedSequence || head.headHash != expectedHash ||
          progress.lastAppliedSequence != expectedSequence ||
          progress.lastAppliedHeadHash != expectedHash) {
        throw const PluginRevocationAccessAuditArchiveRestoreDeniedException(
          'target_progress_head_mismatch',
        );
      }
    }
    return PluginRevocationAccessAuditArchiveRestorePlan(
      manifestId: archiveSet.manifestId,
      manifestDigest: manifestDigest,
      scopeId: archiveSet.scopeId,
      packageCount: archiveSet.packages.length,
      entryCount: verification.verifiedEntries,
      fromSequence: verification.fromSequence!,
      toSequence: verification.toSequence!,
      nextPackageIndex: nextIndex,
      targetSequence: head.sequence,
      targetHeadHash: head.headHash,
      alreadyCompleted: alreadyCompleted,
    );
  }
}
