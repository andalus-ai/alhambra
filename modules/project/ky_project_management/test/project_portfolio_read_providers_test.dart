import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ky_project_management/project/models/project_portfolio_record.dart';
import 'package:ky_project_management/project/ports/project_portfolio_read_port.dart';
import 'package:ky_project_management/project/ports/project_snapshot_store.dart';
import 'package:ky_project_management/project/states/project_portfolio_read_providers.dart';

void main() {
  ProjectPortfolioRecord record(String id) => ProjectPortfolioRecord(
    id: id,
    name: 'Project $id',
    owner: 'Owner',
    client: 'Client',
    startDate: DateTime(2026, 1, 1),
    endDate: DateTime(2026, 1, 10),
    progress: 0.2,
    budgetUsed: 0.3,
    health: ProjectHealth.onTrack,
    milestones: const [],
  );

  final scope = ProjectStorageScope(
    tenantId: 'tenant-a',
    workspaceId: 'workspace-a',
    principalId: 'principal-a',
  );

  test('host overrides produce an asynchronous portfolio snapshot', () async {
    var receivedScope;
    final port = CallbackProjectPortfolioReadPort(
      read: (value) async {
        receivedScope = value;
        return [record('project-a')];
      },
      readOne: (_, __) async => null,
    );
    final container = ProviderContainer(
      overrides: [
        projectPortfolioReadPortProvider.overrideWithValue(port),
        projectPortfolioReadScopeProvider.overrideWithValue(scope),
      ],
    );
    addTearDown(container.dispose);

    final records = await container.read(projectPortfolioRecordsProvider.future);

    expect(receivedScope, same(scope));
    expect(records.single.id, 'project-a');
  });

  test('missing host composition fails closed', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await expectLater(
      container.read(projectPortfolioRecordsProvider.future),
      throwsA(isA<StateError>()),
    );
  });

  test('single record lookup is asynchronous and scoped', () async {
    var receivedScope;
    String? receivedId;
    final port = CallbackProjectPortfolioReadPort(
      read: (_) async => const [],
      readOne: (value, id) async {
        receivedScope = value;
        receivedId = id;
        return record(id);
      },
    );
    final container = ProviderContainer(
      overrides: [
        projectPortfolioReadPortProvider.overrideWithValue(port),
        projectPortfolioReadScopeProvider.overrideWithValue(scope),
      ],
    );
    addTearDown(container.dispose);

    final found = await container.read(
      projectPortfolioRecordProvider('project-b').future,
    );

    expect(receivedScope, same(scope));
    expect(receivedId, 'project-b');
    expect(found?.id, 'project-b');
  });
}
