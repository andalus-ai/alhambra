import 'package:flutter_test/flutter_test.dart';
import 'package:ky_project_management/project/models/project_portfolio_record.dart';
import 'package:ky_project_management/project/ports/project_portfolio_read_port.dart';
import 'package:ky_project_management/project/ports/project_snapshot_store.dart';

void main() {
  final scope = ProjectStorageScope(
    tenantId: ' tenant-a ',
    workspaceId: ' workspace-a ',
    principalId: ' principal-a ',
  );

  const record = ProjectPortfolioRecord(
    id: 'project-a',
    name: 'Project A',
    owner: 'Owner',
    client: 'Client',
    startDate: DateTime(2026, 1, 1),
    endDate: DateTime(2026, 1, 10),
    progress: 0.4,
    budgetUsed: 0.5,
    health: ProjectHealth.onTrack,
    milestones: [],
  );

  test('passes trusted host scope to portfolio and single-record readers', () async {
    ProjectStorageScope? portfolioScope;
    ProjectStorageScope? singleScope;
    String? requestedId;
    final port = CallbackProjectPortfolioReadPort(
      read: (receivedScope) async {
        portfolioScope = receivedScope;
        return [record];
      },
      readOne: (receivedScope, id) async {
        singleScope = receivedScope;
        requestedId = id;
        return record;
      },
    );

    final records = await port.readPortfolio(scope: scope);
    final found = await port.readProject(
      scope: scope,
      projectId: ' project-a ',
    );

    expect(portfolioScope, same(scope));
    expect(singleScope, same(scope));
    expect(requestedId, 'project-a');
    expect(records, [record]);
    expect(found, same(record));
  });

  test('returns an unmodifiable portfolio result', () async {
    final port = CallbackProjectPortfolioReadPort(
      read: (_) async => [record],
      readOne: (_, __) async => record,
    );

    final records = await port.readPortfolio(scope: scope);
    expect(() => records.add(record), throwsUnsupportedError);
  });

  test('rejects an empty project identifier', () async {
    final port = CallbackProjectPortfolioReadPort(
      read: (_) async => const [],
      readOne: (_, __) async => null,
    );

    await expectLater(
      port.readProject(scope: scope, projectId: '  '),
      throwsArgumentError,
    );
  });

  test('rejects a host adapter returning a different project', () async {
    final other = ProjectPortfolioRecord(
      id: 'project-b',
      name: 'Project B',
      owner: 'Owner',
      client: 'Client',
      startDate: DateTime(2026, 1, 1),
      endDate: DateTime(2026, 1, 10),
      progress: 0,
      budgetUsed: 0,
      health: ProjectHealth.onTrack,
      milestones: const [],
    );
    final port = CallbackProjectPortfolioReadPort(
      read: (_) async => const [],
      readOne: (_, __) async => other,
    );

    await expectLater(
      port.readProject(scope: scope, projectId: 'project-a'),
      throwsStateError,
    );
  });
}
