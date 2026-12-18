import 'package:ky_project_management/ky_project_management.dart';

final class ProjectReadConformanceIssue {
  const ProjectReadConformanceIssue({required this.code, required this.message});
  final String code;
  final String message;
  @override
  String toString() => '$code: $message';
}

final class ProjectReadConformanceResult {
  ProjectReadConformanceResult(Iterable<ProjectReadConformanceIssue> issues)
    : issues = List<ProjectReadConformanceIssue>.unmodifiable(issues);
  final List<ProjectReadConformanceIssue> issues;
  bool get isConformant => issues.isEmpty;
  void throwIfNotConformant() {
    if (!isConformant) {
      throw StateError('Project read adapter is not conformant: ${issues.join('; ')}');
    }
  }
}

/// Black-box checks for host Project portfolio read ports.
///
/// Fixture IDs must identify one existing and one absent project. Run only
/// against an isolated test tenant/workspace: invalid-scope probes are issued.
final class ProjectPortfolioReadConformanceSuite {
  const ProjectPortfolioReadConformanceSuite();

  Future<ProjectReadConformanceResult> verify({
    required ProjectPortfolioReadPort port,
    required ProjectStorageScope scope,
    required String existingProjectId,
    required String missingProjectId,
  }) async {
    final issues = <ProjectReadConformanceIssue>[];
    final existingId = existingProjectId.trim();
    final missingId = missingProjectId.trim();
    if (existingId.isEmpty || missingId.isEmpty || existingId == missingId) {
      return ProjectReadConformanceResult([
        const ProjectReadConformanceIssue(
          code: 'fixture.invalid_ids',
          message: 'Existing and missing project IDs must be non-empty and distinct.',
        ),
      ]);
    }

    List<ProjectPortfolioRecord>? records;
    try {
      records = await port.readPortfolio(scope: scope);
    } catch (_) {
      _add(issues, 'portfolio.read_failed',
          'A portfolio read failed for the supplied trusted scope.');
    }
    if (records != null) {
      final ids = <String>{};
      for (final record in records) {
        if (record.id.trim().isEmpty) {
          _add(issues, 'portfolio.empty_project_id',
              'A portfolio record has an empty project ID.');
        } else if (!ids.add(record.id)) {
          _add(issues, 'portfolio.duplicate_project_id',
              'The portfolio contains duplicate project IDs.');
        }
        _checkRecordScope(issues, record, scope, prefix: 'portfolio');
      }
      if (!ids.contains(existingId)) {
        _add(issues, 'fixture.existing_project_not_listed',
            'The configured existing project is absent from the portfolio fixture.');
      }
    }

    ProjectPortfolioRecord? existing;
    try {
      existing = await port.readProject(scope: scope, projectId: existingId);
    } catch (_) {
      _add(issues, 'project.read_failed',
          'The existing project could not be read in the supplied scope.');
    }
    if (existing == null) {
      _add(issues, 'project.existing_missing',
          'The configured existing project returned null.');
    } else {
      if (existing.id != existingId) {
        _add(issues, 'project.id_mismatch',
            'The single-project query returned a different project ID.');
      }
      _checkRecordScope(issues, existing, scope, prefix: 'project');
    }

    try {
      final missing = await port.readProject(scope: scope, projectId: missingId);
      if (missing != null) {
        _add(issues, 'project.missing_returned_record',
            'A project known to be absent returned a record.');
      }
    } catch (_) {
      _add(issues, 'project.missing_query_failed',
          'A missing-project lookup should return null, not fail.');
    }

    await _verifyRejectedScope(issues, port, ProjectStorageScope(
      tenantId: _different(scope.tenantId, 'tenant-probe'),
      workspaceId: scope.workspaceId,
      principalId: scope.principalId,
    ), operation: 'tenant');
    await _verifyRejectedScope(issues, port, ProjectStorageScope(
      tenantId: scope.tenantId,
      workspaceId: _different(scope.workspaceId, 'workspace-probe'),
      principalId: scope.principalId,
    ), operation: 'workspace');
    await _verifyRejectedScope(issues, port, ProjectStorageScope(
      tenantId: scope.tenantId,
      workspaceId: scope.workspaceId,
      principalId: _different(scope.principalId, 'principal-probe'),
    ), operation: 'principal');

    try {
      await port.readProject(scope: scope, projectId: '  ');
      _add(issues, 'project.blank_id_accepted',
          'A blank project ID was accepted.');
    } on ArgumentError {
      // Expected.
    } catch (_) {
      _add(issues, 'project.blank_id_wrong_error',
          'A blank project ID must fail with ArgumentError.');
    }
    return ProjectReadConformanceResult(issues);
  }

  Future<void> _verifyRejectedScope(
    List<ProjectReadConformanceIssue> issues,
    ProjectPortfolioReadPort port,
    ProjectStorageScope invalidScope, {
    required String operation,
  }) async {
    try {
      await port.readPortfolio(scope: invalidScope);
      _add(issues, 'scope.cross_$operation.accepted',
          'A portfolio read accepted a mismatched $operation scope.');
    } on ProjectPortfolioScopeRejected {
      // Expected, standardized fail-closed result.
    } catch (_) {
      _add(issues, 'scope.cross_$operation.wrong_error',
          'A mismatched $operation scope failed for an unexpected reason.');
    }
    try {
      await port.readProject(scope: invalidScope, projectId: 'scope-probe');
      _add(issues, 'scope.project_cross_$operation.accepted',
          'A project read accepted a mismatched $operation scope.');
    } on ProjectPortfolioScopeRejected {
      // Expected, standardized fail-closed result.
    } catch (_) {
      _add(issues, 'scope.project_cross_$operation.wrong_error',
          'A mismatched $operation scope failed for an unexpected reason.');
    }
  }

  void _checkRecordScope(
    List<ProjectReadConformanceIssue> issues,
    ProjectPortfolioRecord record,
    ProjectStorageScope scope, {
    required String prefix,
  }) {
    if (record.tenantId == null || record.tenantId!.trim().isEmpty ||
        record.tenantId!.trim() != scope.tenantId) {
      _add(issues, '$prefix.tenant_scope_mismatch',
          'A returned record has missing or mismatched tenant identity.');
    }
    if (record.workspaceId == null || record.workspaceId!.trim().isEmpty ||
        record.workspaceId!.trim() != scope.workspaceId) {
      _add(issues, '$prefix.workspace_scope_mismatch',
          'A returned record has missing or mismatched workspace identity.');
    }
  }

  String _different(String value, String fallback) =>
      value == fallback ? '$fallback-2' : fallback;

  void _add(List<ProjectReadConformanceIssue> issues, String code, String message) {
    issues.add(ProjectReadConformanceIssue(code: code, message: message));
  }
}
