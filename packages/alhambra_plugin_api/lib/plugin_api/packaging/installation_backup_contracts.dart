/// Backup inventory and disaster-recovery verification contracts for plugin
/// installation state.
///
/// Backup creation, storage, encryption, signing and restore execution remain
/// host-owned. These contracts describe the evidence Alhambra needs to assess
/// whether a backup set is complete and whether an isolated restore was tested.
enum PluginInstallBackupComponentKind {
  journalDatabase,
  installedPluginRecords,
  pluginFilesystem,
  auditArchiveObject,
  hostConfiguration,
}

enum PluginInstallBackupCheckStatus {
  passed,
  failed,
  unavailable,
  skipped,
}

enum PluginInstallBackupVerificationStatus {
  verified,
  incomplete,
  failed,
  unsupported,
}

enum PluginInstallBackupRestoreStatus {
  restoredAndVerified,
  restoredWithWarnings,
  failed,
  notAttempted,
}

/// Immutable inventory entry for one backup artifact.
///
/// [objectReference] is an opaque host-owned reference, never a filesystem path
/// or credential. Digest algorithm and encoding are declared explicitly.
final class PluginInstallBackupComponent {
  final String componentId;
  final PluginInstallBackupComponentKind kind;
  final String objectReference;
  final String consistencyGroupId;
  final DateTime capturedAt;
  final int byteLength;
  final String digestAlgorithm;
  final String digest;
  final bool required;

  PluginInstallBackupComponent({
    required this.componentId,
    required this.kind,
    required this.objectReference,
    required this.consistencyGroupId,
    required this.capturedAt,
    required this.byteLength,
    required this.digestAlgorithm,
    required this.digest,
    this.required = true,
  }) {
    _requireText(componentId, 'componentId');
    _requireText(objectReference, 'objectReference');
    _requireText(consistencyGroupId, 'consistencyGroupId');
    _requireText(digestAlgorithm, 'digestAlgorithm');
    _requireText(digest, 'digest');
    if (byteLength < 0) {
      throw ArgumentError.value(byteLength, 'byteLength');
    }
  }
}

/// Inventory for one coordinated backup point.
final class PluginInstallBackupManifest {
  final String backupId;
  final DateTime createdAt;
  final int formatVersion;
  final List<PluginInstallBackupComponent> components;

  PluginInstallBackupManifest({
    required this.backupId,
    required this.createdAt,
    required this.formatVersion,
    required List<PluginInstallBackupComponent> components,
  }) : components = List.unmodifiable(components) {
    _requireText(backupId, 'backupId');
    if (formatVersion < 1) {
      throw ArgumentError.value(formatVersion, 'formatVersion');
    }
    if (components.isEmpty) {
      throw ArgumentError('A backup manifest must contain at least one component.');
    }
    final ids = <String>{};
    for (final component in components) {
      if (!ids.add(component.componentId)) {
        throw ArgumentError('Duplicate backup component ID: ${component.componentId}');
      }
      if (component.capturedAt.isAfter(createdAt)) {
        throw ArgumentError('A component cannot be captured after the manifest creation time.');
      }
    }
  }

  List<PluginInstallBackupComponent> componentsOf(
    PluginInstallBackupComponentKind kind,
  ) => List.unmodifiable(components.where((component) => component.kind == kind));

  /// Checks that required stateful components share one coordinated snapshot.
  ///
  /// Archive objects and host configuration may be immutable/external and are
  /// intentionally excluded from the consistency group requirement.
  List<String> consistencyFindings() {
    const coordinatedKinds = {
      PluginInstallBackupComponentKind.journalDatabase,
      PluginInstallBackupComponentKind.installedPluginRecords,
      PluginInstallBackupComponentKind.pluginFilesystem,
    };
    final coordinated = components
        .where((component) => component.required && coordinatedKinds.contains(component.kind))
        .toList();
    final findings = <String>[];
    for (final kind in coordinatedKinds) {
      if (!coordinated.any((component) => component.kind == kind)) {
        findings.add('Required coordinated component is missing: ${kind.name}.');
      }
    }
    final groups = coordinated.map((component) => component.consistencyGroupId).toSet();
    if (groups.length > 1) {
      findings.add('Required stateful components belong to different consistency groups.');
    }
    return List.unmodifiable(findings);
  }
}

/// Result returned by a host artifact verifier for one inventory entry.
final class PluginInstallBackupComponentCheck {
  final String componentId;
  final PluginInstallBackupCheckStatus status;
  final bool? digestMatches;
  final bool? readable;
  final DateTime checkedAt;
  final String? detail;

  PluginInstallBackupComponentCheck({
    required this.componentId,
    required this.status,
    required this.checkedAt,
    this.digestMatches,
    this.readable,
    this.detail,
  }) {
    _requireText(componentId, 'componentId');
  }
}

/// Host-owned verifier checks object availability, readability and digest.
abstract interface class PluginInstallBackupArtifactVerifier {
  Future<PluginInstallBackupComponentCheck> verifyComponent(
    PluginInstallBackupComponent component,
  );
}

/// Aggregated verification result for a complete manifest.
final class PluginInstallBackupVerificationReport {
  final String backupId;
  final PluginInstallBackupVerificationStatus status;
  final DateTime startedAt;
  final DateTime completedAt;
  final List<PluginInstallBackupComponentCheck> checks;
  final List<String> findings;

  PluginInstallBackupVerificationReport({
    required this.backupId,
    required this.status,
    required this.startedAt,
    required this.completedAt,
    required List<PluginInstallBackupComponentCheck> checks,
    List<String> findings = const [],
  })  : checks = List.unmodifiable(checks),
        findings = List.unmodifiable(findings) {
    _requireText(backupId, 'backupId');
    if (completedAt.isBefore(startedAt)) {
      throw ArgumentError('completedAt must not be before startedAt.');
    }
    final ids = checks.map((check) => check.componentId).toSet();
    if (ids.length != checks.length) {
      throw ArgumentError('Verification report contains duplicate component checks.');
    }
  }
}

/// Opaque isolated restore target. The host must ensure it cannot mutate
/// production stores, plugin directories, or live registrations.
final class PluginInstallBackupRestoreTarget {
  final String targetId;
  final bool isolated;
  final String? environmentLabel;

  const PluginInstallBackupRestoreTarget({
    required this.targetId,
    required this.isolated,
    this.environmentLabel,
  });
}

/// Result of an isolated restore drill. Duration is derived from timestamps.
final class PluginInstallBackupRestoreReport {
  final String backupId;
  final PluginInstallBackupRestoreStatus status;
  final DateTime startedAt;
  final DateTime completedAt;
  final String targetId;
  final bool productionStateModified;
  final List<String> findings;

  PluginInstallBackupRestoreReport({
    required this.backupId,
    required this.status,
    required this.startedAt,
    required this.completedAt,
    required this.targetId,
    required this.productionStateModified,
    List<String> findings = const [],
  }) : findings = List.unmodifiable(findings) {
    _requireText(backupId, 'backupId');
    _requireText(targetId, 'targetId');
    if (completedAt.isBefore(startedAt)) {
      throw ArgumentError('completedAt must not be before startedAt.');
    }
  }

  Duration get duration => completedAt.difference(startedAt);
}

/// Host-owned restore drill. Implementations must reject non-isolated targets
/// and must not modify production state.
abstract interface class PluginInstallBackupRestoreProbe {
  Future<PluginInstallBackupRestoreReport> restoreAndVerify({
    required PluginInstallBackupManifest manifest,
    required PluginInstallBackupRestoreTarget target,
    required PluginInstallBackupArtifactVerifier artifactVerifier,
  });
}

/// Recovery objectives are host policy, not guarantees made by the framework.
final class PluginInstallRecoveryObjectives {
  final Duration? recoveryPointObjective;
  final Duration? recoveryTimeObjective;

  PluginInstallRecoveryObjectives({
    this.recoveryPointObjective,
    this.recoveryTimeObjective,
  }) {
    if (recoveryPointObjective != null &&
        recoveryPointObjective! < Duration.zero) {
      throw ArgumentError.value(recoveryPointObjective, 'recoveryPointObjective');
    }
    if (recoveryTimeObjective != null &&
        recoveryTimeObjective! < Duration.zero) {
      throw ArgumentError.value(recoveryTimeObjective, 'recoveryTimeObjective');
    }
  }
}

/// Measured recovery-point age and isolated restore duration against host
/// objectives. Missing measurements are not interpreted as success.
final class PluginInstallRecoveryObjectiveAssessment {
  final Duration? observedRecoveryPointAge;
  final Duration? observedRecoveryDuration;
  final bool? recoveryPointObjectiveMet;
  final bool? recoveryTimeObjectiveMet;

  const PluginInstallRecoveryObjectiveAssessment({
    required this.observedRecoveryPointAge,
    required this.observedRecoveryDuration,
    required this.recoveryPointObjectiveMet,
    required this.recoveryTimeObjectiveMet,
  });
}

void _requireText(String value, String name) {
  if (value.trim().isEmpty || value.length > 2048) {
    throw ArgumentError.value(value, name, 'Must be non-empty and at most 2048 characters.');
  }
}


/// Deterministic orchestration for manifest consistency and host artifact
/// verification. The verifier owns object retrieval and cryptographic checks.
final class PluginInstallBackupVerificationService {
  final PluginInstallBackupArtifactVerifier artifactVerifier;

  const PluginInstallBackupVerificationService(this.artifactVerifier);

  Future<PluginInstallBackupVerificationReport> verify(
    PluginInstallBackupManifest manifest,
  ) async {
    final startedAt = DateTime.now().toUtc();
    final findings = <String>[...manifest.consistencyFindings()];
    final checks = <PluginInstallBackupComponentCheck>[];

    for (final component in manifest.components) {
      try {
        final check = await artifactVerifier.verifyComponent(component);
        if (check.componentId != component.componentId) {
          findings.add('Verifier returned a mismatched component ID for ${component.componentId}.');
          checks.add(PluginInstallBackupComponentCheck(
            componentId: component.componentId,
            status: PluginInstallBackupCheckStatus.failed,
            checkedAt: DateTime.now().toUtc(),
            detail: 'Verifier returned component ID ${check.componentId}.',
          ));
          continue;
        }
        if (check.status == PluginInstallBackupCheckStatus.passed &&
            (check.digestMatches != true || check.readable != true)) {
          findings.add('Component ${component.componentId} passed without positive digest and readability evidence.');
          checks.add(PluginInstallBackupComponentCheck(
            componentId: component.componentId,
            status: PluginInstallBackupCheckStatus.failed,
            checkedAt: check.checkedAt,
            digestMatches: check.digestMatches,
            readable: check.readable,
            detail: 'A passed check requires digestMatches=true and readable=true.',
          ));
        } else {
          checks.add(check);
        }
      } catch (error) {
        checks.add(PluginInstallBackupComponentCheck(
          componentId: component.componentId,
          status: PluginInstallBackupCheckStatus.unavailable,
          checkedAt: DateTime.now().toUtc(),
          detail: 'Artifact verification could not be completed; inspect restricted host logs.',
        ));
      }
    }

    final requiredFailed = manifest.components.any((component) {
      final check = checks.where((item) => item.componentId == component.componentId);
      return component.required &&
          (check.isEmpty || check.first.status == PluginInstallBackupCheckStatus.failed);
    });
    final requiredUnavailable = manifest.components.any((component) {
      final check = checks.where((item) => item.componentId == component.componentId);
      return component.required &&
          (check.isEmpty ||
              check.first.status == PluginInstallBackupCheckStatus.unavailable ||
              check.first.status == PluginInstallBackupCheckStatus.skipped);
    });
    final optionalProblem = manifest.components.any((component) {
      final check = checks.where((item) => item.componentId == component.componentId);
      return !component.required &&
          (check.isEmpty || check.first.status != PluginInstallBackupCheckStatus.passed);
    });

    final status = requiredFailed
        ? PluginInstallBackupVerificationStatus.failed
        : (findings.isNotEmpty || requiredUnavailable || optionalProblem)
            ? PluginInstallBackupVerificationStatus.incomplete
            : PluginInstallBackupVerificationStatus.verified;

    return PluginInstallBackupVerificationReport(
      backupId: manifest.backupId,
      status: status,
      startedAt: startedAt,
      completedAt: DateTime.now().toUtc(),
      checks: checks,
      findings: findings,
    );
  }
}
