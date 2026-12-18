import 'package:alhambra_core/alhambra_core.dart';
import 'package:alhambra_identity/alhambra_identity.dart';
import 'package:alhambra_plugin_project/alhambra_plugin_project.dart';
import 'package:alhambra_project_test/alhambra_project_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ky_project_management/ky_project_management.dart';

final class _Authorization implements AuthorizationService {
  int calls = 0;
  @override
  Future<AuthorizationDecision> authorize(AuthorizationRequest request) async {
    calls++;
    return const AuthorizationDecision.allow();
  }
  @override
  Future<bool> isAllowed(AuthorizationRequest request) async =>
      (await authorize(request)).allowed;
}
final class _Delegate implements ProjectPortfolioReadPort {
  final records = <ProjectPortfolioRecord>[
    ProjectPortfolioRecord(
      id: 'fixture-project', tenantId: 'tenant-a', workspaceId: 'workspace-a',
      name: 'Fixture', owner: 'Owner', client: 'Client',
      startDate: DateTime.utc(2026), endDate: DateTime.utc(2026, 12, 31),
      progress: 0, budgetUsed: 0, health: ProjectHealth.onTrack, milestones: const [],
    ),
  ];
  @override
  Future<List<ProjectPortfolioRecord>> readPortfolio({required ProjectStorageScope scope}) async => records;
  @override
  Future<ProjectPortfolioRecord?> readProject({required ProjectStorageScope scope, required String projectId}) async {
    for (final record in records) { if (record.id == projectId) return record; }
    return null;
  }
}
void main() {
  test('authorized Project adapter satisfies reusable read contract', () async {
    final scope = ProjectStorageScope(tenantId:'tenant-a',workspaceId:'workspace-a',principalId:'user-a');
    final authorization = _Authorization();
    final port = AuthorizedProjectPortfolioReadPort(
      delegate:_Delegate(), authorization:authorization,
      context:ProjectPortfolioAuthorizationContext(
        principal:const UserPrincipal(userId:UserId('user-a')),scope:scope,
      ),
    );
    final result = await const ProjectPortfolioReadConformanceSuite().verify(
      port:port,scope:scope,existingProjectId:'fixture-project',missingProjectId:'fixture-absent',
    );
    expect(result.isConformant,isTrue,reason:result.issues.toString());
    // Positive portfolio, existing-item and missing-item reads are authorized.
    // Invalid-scope and blank-ID probes stop before the policy service.
    expect(authorization.calls,3);
  });
}
