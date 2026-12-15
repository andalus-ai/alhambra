import 'package:alhambra_core/alhambra_core.dart';
import 'package:alhambra_identity/alhambra_identity.dart';
import 'package:ky_project_management/ky_project_management.dart';

/// Immutable identity and resource scope for one Project read boundary.
final class ProjectPortfolioAuthorizationContext {
  ProjectPortfolioAuthorizationContext({
    required this.principal,
    required this.scope,
  }) {
    final principalId = switch (principal) {
      UserPrincipal(:final userId) => userId.value,
      AgentPrincipal(:final agentId) => agentId,
      ServicePrincipal(:final serviceId) => serviceId,
      SystemPrincipal() => 'system',
    };
    if (principalId.trim().isEmpty ||
        principalId.trim() != scope.principalId) {
      throw ArgumentError(
        'Project authorization principal must match the trusted storage scope.',
      );
    }
  }

  final Principal principal;
  final ProjectStorageScope scope;

  OrganizationId get organizationId => OrganizationId(scope.tenantId);
  WorkspaceId get workspaceId => WorkspaceId(scope.workspaceId);
}

/// A read was rejected or authorization could not be established.
final class ProjectPortfolioAccessDenied implements Exception {
  const ProjectPortfolioAccessDenied(this.operation);

  final String operation;

  @override
  String toString() => 'Project portfolio access denied ($operation).';
}

/// Decorates host queries with authorization and returned-row scope checks.
///
/// The host query must still apply tenant/workspace predicates in the actual
/// database/API query. This decorator validates the identity carried back by
/// each record; it cannot compensate for a dishonest or incorrectly mapped
/// data source.
final class AuthorizedProjectPortfolioReadPort
    implements ProjectPortfolioReadPort {
  AuthorizedProjectPortfolioReadPort({
    required ProjectPortfolioReadPort delegate,
    required AuthorizationService authorization,
    required ProjectPortfolioAuthorizationContext context,
  }) : _delegate = delegate,
       _authorization = authorization,
       _context = context;

  static const portfolioReadPermission = Permission(
    resource: 'project',
    action: 'read',
  );
  static const projectReadPermission = Permission(
    resource: 'project',
    action: 'read',
  );

  final ProjectPortfolioReadPort _delegate;
  final AuthorizationService _authorization;
  final ProjectPortfolioAuthorizationContext _context;

  @override
  Future<List<ProjectPortfolioRecord>> readPortfolio({
    required ProjectStorageScope scope,
  }) async {
    _requireExactScope(scope, 'portfolio');
    await _authorize(
      operation: 'portfolio',
      resource: AccessResource(
        type: 'project_portfolio',
        id: _context.workspaceId,
        organizationId: _context.organizationId,
      ),
      context: {
        'workspaceId': _context.scope.workspaceId,
        'tenantId': _context.scope.tenantId,
        'operation': 'portfolio.read',
      },
    );

    final records = await _delegate.readPortfolio(scope: _context.scope);
    for (final record in records) {
      _requireRecordScope(record, 'portfolio');
    }
    return List<ProjectPortfolioRecord>.unmodifiable(records);
  }

  @override
  Future<ProjectPortfolioRecord?> readProject({
    required ProjectStorageScope scope,
    required String projectId,
  }) async {
    _requireExactScope(scope, 'project');
    final normalizedId = projectId.trim();
    if (normalizedId.isEmpty) {
      throw ArgumentError.value(projectId, 'projectId', 'must not be empty');
    }

    await _authorize(
      operation: 'project',
      resource: AccessResource(
        type: 'project',
        id: AlhambraId(normalizedId),
        organizationId: _context.organizationId,
      ),
      context: {
        'workspaceId': _context.scope.workspaceId,
        'tenantId': _context.scope.tenantId,
        'operation': 'project.read',
      },
    );

    final record = await _delegate.readProject(
      scope: _context.scope,
      projectId: normalizedId,
    );
    if (record != null) {
      if (record.id != normalizedId) {
        throw StateError('Project query returned a different resource.');
      }
      _requireRecordScope(record, 'project');
    }
    return record;
  }

  void _requireRecordScope(ProjectPortfolioRecord record, String operation) {
    if (record.tenantId == null ||
        record.workspaceId == null ||
        record.tenantId!.trim().isEmpty ||
        record.workspaceId!.trim().isEmpty ||
        record.tenantId!.trim() != _context.scope.tenantId ||
        record.workspaceId!.trim() != _context.scope.workspaceId) {
      throw ProjectPortfolioAccessDenied(operation);
    }
  }

  void _requireExactScope(ProjectStorageScope supplied, String operation) {
    if (supplied.tenantId != _context.scope.tenantId ||
        supplied.workspaceId != _context.scope.workspaceId ||
        supplied.principalId != _context.scope.principalId) {
      throw ProjectPortfolioScopeRejected(operation);
    }
  }

  Future<void> _authorize({
    required String operation,
    required AccessResource resource,
    required Map<String, Object?> context,
  }) async {
    try {
      final decision = await _authorization.authorize(
        AuthorizationRequest(
          principal: _context.principal,
          permission: operation == 'portfolio'
              ? portfolioReadPermission
              : projectReadPermission,
          resource: resource,
          organizationId: _context.organizationId,
          context: Map<String, Object?>.unmodifiable(context),
        ),
      );
      if (!decision.allowed) {
        throw ProjectPortfolioAccessDenied(operation);
      }
    } on ProjectPortfolioAccessDenied {
      rethrow;
    } catch (_) {
      throw ProjectPortfolioAccessDenied(operation);
    }
  }
}
