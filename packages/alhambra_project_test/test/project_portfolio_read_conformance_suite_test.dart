import 'package:alhambra_project_test/alhambra_project_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ky_project_management/ky_project_management.dart';
final class _Port implements ProjectPortfolioReadPort {
  _Port({required this.scope,required this.records});
  final ProjectStorageScope scope;
  final List<ProjectPortfolioRecord> records;
  int portfolioQueries=0, projectQueries=0;
  @override
  Future<List<ProjectPortfolioRecord>> readPortfolio({required ProjectStorageScope scope}) async {
    portfolioQueries++; _check(scope); return List.unmodifiable(records);
  }
  @override
  Future<ProjectPortfolioRecord?> readProject({required ProjectStorageScope scope,required String projectId}) async {
    projectQueries++; _check(scope);
    if(projectId.trim().isEmpty) throw ArgumentError.value(projectId,'projectId');
    for(final r in records){if(r.id==projectId)return r;} return null;
  }
  void _check(ProjectStorageScope s) {
    if(s.tenantId!=scope.tenantId||s.workspaceId!=scope.workspaceId||s.principalId!=scope.principalId) {
      throw ProjectPortfolioScopeRejected('test');
    }
  }
}
ProjectPortfolioRecord _record({required String id,String tenant='tenant-a',String workspace='workspace-a'})=>ProjectPortfolioRecord(
  id:id,tenantId:tenant,workspaceId:workspace,name:'Project $id',owner:'Owner',client:'Client',
  startDate:DateTime.utc(2026),endDate:DateTime.utc(2026,12,31),progress:0,budgetUsed:0,
  health:ProjectHealth.onTrack,milestones:const [],
);
void main(){
  const suite=ProjectPortfolioReadConformanceSuite();
  final scope=ProjectStorageScope(tenantId:'tenant-a',workspaceId:'workspace-a',principalId:'user-a');
  test('accepts correctly scoped adapter',() async {
    final p=_Port(scope:scope,records:[_record(id:'project-1')]);
    final r=await suite.verify(port:p,scope:scope,existingProjectId:'project-1',missingProjectId:'project-missing');
    expect(r.isConformant,isTrue,reason:r.issues.toString());
    expect(p.portfolioQueries,4); expect(p.projectQueries,6);
  });
  test('reports cross-tenant rows',() async {
    final p=_Port(scope:scope,records:[_record(id:'project-1',tenant:'tenant-b')]);
    final r=await suite.verify(port:p,scope:scope,existingProjectId:'project-1',missingProjectId:'project-missing');
    expect(r.issues.map((e)=>e.code),contains('portfolio.tenant_scope_mismatch'));
  });
  test('reports cross-workspace rows',() async {
    final p=_Port(scope:scope,records:[_record(id:'project-1',workspace:'workspace-b')]);
    final r=await suite.verify(port:p,scope:scope,existingProjectId:'project-1',missingProjectId:'project-missing');
    expect(r.issues.map((e)=>e.code),contains('portfolio.workspace_scope_mismatch'));
  });
  test('rejects invalid fixture IDs before adapter calls',() async {
    final p=_Port(scope:scope,records:[_record(id:'project-1')]);
    final r=await suite.verify(port:p,scope:scope,existingProjectId:' ',missingProjectId:'project-missing');
    expect(r.issues.single.code,'fixture.invalid_ids');
    expect(p.portfolioQueries,0); expect(p.projectQueries,0);
  });
}
