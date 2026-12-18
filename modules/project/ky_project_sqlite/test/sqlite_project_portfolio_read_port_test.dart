import 'package:alhambra_data_sqlite/alhambra_data_sqlite.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ky_project_management/ky_project_management.dart';
import 'package:ky_project_sqlite/ky_project_sqlite.dart';

void main() {
  late Sqlite3Database database;
  late SqliteProjectPortfolioReadPort port;

  final tenantAWorkspaceA = ProjectStorageScope(
    tenantId: 'tenant-a',
    workspaceId: 'workspace-a',
    principalId: 'principal-a',
  );
  final tenantAWorkspaceB = ProjectStorageScope(
    tenantId: 'tenant-a',
    workspaceId: 'workspace-b',
    principalId: 'principal-a',
  );
  final tenantBWorkspaceA = ProjectStorageScope(
    tenantId: 'tenant-b',
    workspaceId: 'workspace-a',
    principalId: 'principal-b',
  );

  ProjectPortfolioRecord record({
    required String id,
    required String tenant,
    required String workspace,
    String name = 'Example project',
  }) => ProjectPortfolioRecord(
    id: id,
    tenantId: tenant,
    workspaceId: workspace,
    name: name,
    owner: 'Owner',
    client: 'Client',
    startDate: DateTime.utc(2026, 1, 1),
    endDate: DateTime.utc(2026, 1, 31),
    progress: 0.5,
    budgetUsed: 0.25,
    health: ProjectHealth.onTrack,
    milestones: const [
      ProjectMilestone(
        label: 'Milestone',
        dueDate: DateTime.utc(2026, 1, 15),
        isComplete: false,
      ),
    ],
    risks: const [
      ProjectDeliveryRisk(
        title: 'Risk',
        detail: 'Detail',
        severity: ProjectHealth.atRisk,
      ),
    ],
    team: const [
      ProjectTeamMember(name: 'Member', role: 'Lead', allocation: 0.5),
    ],
    timelineTaskIds: const ['task-1'],
    customAttributes: const [
      ProjectCustomAttribute(
        key: 'region',
        label: 'Region',
        type: ProjectCustomAttributeType.choice,
        value: 'West Java',
        options: ['West Java', 'East Java'],
        isPinned: true,
      ),
    ],
  );

  setUp(() async {
    now = DateTime.utc(2026, 12, 18, 8);
    database = Sqlite3Database.memory();
    await database.open();
    port = SqliteProjectPortfolioReadPort(database);
    await port.initialize();
  });

  tearDown(() async {
    await database.close();
  });

  test('queries are constrained by both tenant and workspace', () async {
    await port.saveRecord(
      scope: tenantAWorkspaceA,
      record: record(id: 'same-id', tenant: 'tenant-a', workspace: 'workspace-a'),
    );
    await port.saveRecord(
      scope: tenantAWorkspaceB,
      record: record(id: 'same-id', tenant: 'tenant-a', workspace: 'workspace-b'),
    );
    await port.saveRecord(
      scope: tenantBWorkspaceA,
      record: record(id: 'same-id', tenant: 'tenant-b', workspace: 'workspace-a'),
    );

    final rows = await port.readPortfolio(scope: tenantAWorkspaceA);
    expect(rows, hasLength(1));
    expect(rows.single.tenantId, 'tenant-a');
    expect(rows.single.workspaceId, 'workspace-a');

    final project = await port.readProject(
      scope: tenantAWorkspaceA,
      projectId: 'same-id',
    );
    expect(project?.tenantId, 'tenant-a');
    expect(project?.workspaceId, 'workspace-a');

    expect(
      await port.readProject(scope: tenantAWorkspaceA, projectId: 'missing'),
      isNull,
    );
  });

  test('persists and restores all nested portfolio fields', () async {
    final source = record(
      id: 'project-1',
      tenant: 'tenant-a',
      workspace: 'workspace-a',
    );
    await port.saveRecord(scope: tenantAWorkspaceA, record: source);

    final restored = (await port.readPortfolio(scope: tenantAWorkspaceA)).single;
    expect(restored.id, source.id);
    expect(restored.name, source.name);
    expect(restored.startDate, source.startDate);
    expect(restored.endDate, source.endDate);
    expect(restored.progress, source.progress);
    expect(restored.budgetUsed, source.budgetUsed);
    expect(restored.health, source.health);
    expect(restored.milestones, hasLength(1));
    expect(restored.risks, hasLength(1));
    expect(restored.team, hasLength(1));
    expect(restored.timelineTaskIds, source.timelineTaskIds);
    expect(restored.customAttributes.single, source.customAttributes.single);
  });

  test('rejects records whose persisted scope does not match write scope', () async {
    expect(
      () => port.saveRecord(
        scope: tenantAWorkspaceA,
        record: record(
          id: 'wrong-scope',
          tenant: 'tenant-b',
          workspace: 'workspace-a',
        ),
      ),
      throwsA(isA<ProjectPortfolioScopeRejected>()),
    );
  });

  test('rejects empty project identifiers', () async {
    expect(
      () => port.readProject(scope: tenantAWorkspaceA, projectId: '  '),
      throwsArgumentError,
    );
  });

  test('does not turn malformed persisted payloads into empty results', () async {
    await database.execute('''
      INSERT INTO alhambra_project_portfolio
        (tenant_id, workspace_id, project_id, payload_json)
      VALUES (:tenant, :workspace, :project, :payload)
    ''', parameters: {
      'tenant': 'tenant-a',
      'workspace': 'workspace-a',
      'project': 'broken',
      'payload': '{not-json',
    });

    expect(
      () => port.readPortfolio(scope: tenantAWorkspaceA),
      throwsFormatException,
    );
  });

  test('deletes only the exact tenant/workspace row', () async {
    await port.saveRecord(
      scope: tenantAWorkspaceA,
      record: record(id: 'shared', tenant: 'tenant-a', workspace: 'workspace-a'),
    );
    await port.saveRecord(
      scope: tenantAWorkspaceB,
      record: record(id: 'shared', tenant: 'tenant-a', workspace: 'workspace-b'),
    );

    await port.deleteProject(scope: tenantAWorkspaceA, projectId: 'shared');

    expect(await port.readProject(scope: tenantAWorkspaceA, projectId: 'shared'), isNull);
    expect(await port.readProject(scope: tenantAWorkspaceB, projectId: 'shared'), isNotNull);
  });
}
