import 'package:alhambra_core/alhambra_core.dart';
import 'package:alhambra_identity/alhambra_identity.dart';
import 'package:alhambra_plugin_project/alhambra_plugin_project.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ky_project_management/ky_project_management.dart';

final class _Authorization implements AuthorizationService {
  AuthorizationDecision decision = const AuthorizationDecision.allow();
  AuthorizationRequest? lastRequest;
  Object? failure;
  int calls = 0;

  @override
  Future<AuthorizationDecision> authorize(AuthorizationRequest request) async {
    calls++;
    lastRequest = request;
    if (failure case final error?) throw error;
    return decision;
  }

  @override
  Future<bool> isAllowed(AuthorizationRequest request) async =>
      (await authorize(request)).allowed;
}

final class _Delegate implements ProjectPortfolioReadPort {
  int portfolioCalls = 0;
  int projectCalls = 0;
  ProjectStorageScope? lastScope;
  String? lastProjectId;
  List<ProjectPortfolioRecord> records = const [];
  ProjectPortfolioRecord? project;

  @override
  Future<List<ProjectPortfolioRecord>> readPortfolio({
    required ProjectStorageScope scope,
  }) async {
    portfolioCalls++;
    lastScope = scope;
    return records;
  }

  @override
  Future<ProjectPortfolioRecord?> readProject({
    required ProjectStorageScope scope,
    required String projectId,
  }) async {
    projectCalls++;
    lastScope = scope;
    lastProjectId = projectId;
    return project;
  }
}

ProjectStorageScope _scope({
  String tenant = 'tenant-a',
  String workspace = 'workspace-a',
  String principal = 'user-a',
}) => ProjectStorageScope(
  tenantId: tenant,
  workspaceId: workspace,
  principalId: principal,
);

ProjectPortfolioRecord _record({
  String id = 'project-42',
  String? tenant = 'tenant-a',
  String? workspace = 'workspace-a',
}) => ProjectPortfolioRecord(
  id: id,
  tenantId: tenant,
  workspaceId: workspace,
  name: 'Project',
  owner: 'Owner',
  client: 'Client',
  startDate: DateTime.utc(2026),
  endDate: DateTime.utc(2026, 12, 31),
  progress: 0,
  budgetUsed: 0,
  health: ProjectHealth.onTrack,
  milestones: const [],
);

void main() {
  group('ProjectPortfolioAuthorizationContext', () {
    test('rejects principal and storage-scope identity mismatch', () {
      expect(
        () => ProjectPortfolioAuthorizationContext(
          principal: const UserPrincipal(userId: UserId('user-b')),
          scope: _scope(),
        ),
        throwsArgumentError,
      );
    });

    test('derives organization and workspace from trusted scope', () {
      final context = ProjectPortfolioAuthorizationContext(
        principal: const UserPrincipal(userId: UserId('user-a')),
        scope: _scope(),
      );
      expect(context.organizationId, const OrganizationId('tenant-a'));
      expect(context.workspaceId, const WorkspaceId('workspace-a'));
    });
  });

  group('AuthorizedProjectPortfolioReadPort', () {
    late _Authorization authorization;
    late _Delegate delegate;
    late ProjectStorageScope scope;
    late AuthorizedProjectPortfolioReadPort port;

    setUp(() {
      authorization = _Authorization();
      delegate = _Delegate();
      scope = _scope();
      port = AuthorizedProjectPortfolioReadPort(
        delegate: delegate,
        authorization: authorization,
        context: ProjectPortfolioAuthorizationContext(
          principal: const UserPrincipal(userId: UserId('user-a')),
          scope: scope,
        ),
      );
    });

    test('authorizes portfolio before invoking the delegate', () async {
      delegate.records = [_record()];
      final records = await port.readPortfolio(scope: scope);

      expect(authorization.calls, 1);
      expect(delegate.portfolioCalls, 1);
      expect(records.single.tenantId, 'tenant-a');
      expect(authorization.lastRequest?.principal,
          const UserPrincipal(userId: UserId('user-a')));
      expect(authorization.lastRequest?.permission.key, 'project:read');
      expect(authorization.lastRequest?.resource.type, 'project_portfolio');
      expect(authorization.lastRequest?.organizationId,
          const OrganizationId('tenant-a'));
      expect(delegate.lastScope, same(scope));
      expect(() => records.add(_record()), throwsUnsupportedError);
    });

    test('rejects portfolio rows from another tenant', () async {
      delegate.records = [_record(tenant: 'tenant-b')];

      await expectLater(
        port.readPortfolio(scope: scope),
        throwsA(isA<ProjectPortfolioAccessDenied>()),
      );
    });

    test('rejects portfolio rows from another workspace', () async {
      delegate.records = [_record(workspace: 'workspace-b')];

      await expectLater(
        port.readPortfolio(scope: scope),
        throwsA(isA<ProjectPortfolioAccessDenied>()),
      );
    });

    test('rejects legacy rows without explicit scope identity', () async {
      delegate.records = [_record(tenant: null, workspace: null)];

      await expectLater(
        port.readPortfolio(scope: scope),
        throwsA(isA<ProjectPortfolioAccessDenied>()),
      );
    });

    test('authorizes every individual project read before delegate', () async {
      delegate.project = _record();
      final result = await port.readProject(
        scope: scope,
        projectId: ' project-42 ',
      );

      expect(authorization.calls, 1);
      expect(delegate.projectCalls, 1);
      expect(authorization.lastRequest?.resource.id.value, 'project-42');
      expect(authorization.lastRequest?.resource.type, 'project');
      expect(delegate.lastProjectId, 'project-42');
      expect(result?.workspaceId, 'workspace-a');
    });

    test('rejects an individually returned project from another scope', () async {
      delegate.project = _record(tenant: 'tenant-b');

      await expectLater(
        port.readProject(scope: scope, projectId: 'project-42'),
        throwsA(isA<ProjectPortfolioAccessDenied>()),
      );
    });

    test('rejects a different project resource returned by the query', () async {
      delegate.project = _record(id: 'project-99');

      await expectLater(
        port.readProject(scope: scope, projectId: 'project-42'),
        throwsA(isA<StateError>()),
      );
    });

    test('denial prevents all delegate access', () async {
      authorization.decision = const AuthorizationDecision.deny('not allowed');

      await expectLater(
        port.readPortfolio(scope: scope),
        throwsA(isA<ProjectPortfolioAccessDenied>()),
      );
      expect(delegate.portfolioCalls, 0);
    });

    test('authorization service failure fails closed', () async {
      authorization.failure = StateError('private policy detail');

      await expectLater(
        port.readProject(scope: scope, projectId: 'project-42'),
        throwsA(isA<ProjectPortfolioAccessDenied>()),
      );
      expect(delegate.projectCalls, 0);
    });

    test('rejects a caller-supplied cross-scope query', () async {
      await expectLater(
        port.readPortfolio(scope: _scope(tenant: 'tenant-b')),
        throwsA(isA<ProjectPortfolioScopeRejected>()),
      );
      expect(authorization.calls, 0);
      expect(delegate.portfolioCalls, 0);
    });

    test('rejects empty project IDs before authorization', () async {
      await expectLater(
        port.readProject(scope: scope, projectId: '  '),
        throwsArgumentError,
      );
      expect(authorization.calls, 0);
      expect(delegate.projectCalls, 0);
    });
  });
}
