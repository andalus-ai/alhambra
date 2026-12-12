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

  ProjectStorageScope scope(String tenant) => ProjectStorageScope(
    tenantId: tenant,
    workspaceId: 'workspace-$tenant',
    principalId: 'principal-$tenant',
  );

  test('atomic host binding supplies port and trusted scope together', () async {
    ProjectStorageScope? receivedScope;
    final port = CallbackProjectPortfolioReadPort(
      read: (value) async {
        receivedScope = value;
        return [record('project-a')];
      },
      readOne: (_, __) async => null,
    );
    final context = ProjectPortfolioReadContext(port: port, scope: scope('a'));
    final container = ProviderContainer(
      overrides: [projectPortfolioReadContextProvider.overrideWithValue(context)],
    );
    addTearDown(container.dispose);

    final records = await container.read(projectPortfolioRecordsProvider.future);

    expect(container.read(projectPortfolioReadContextProvider), same(context));
    expect(receivedScope, same(context.scope));
    expect(records.single.id, 'project-a');
  });

  test('legacy granular host overrides remain compatible', () async {
    ProjectStorageScope? receivedScope;
    final hostScope = scope('legacy');
    final port = CallbackProjectPortfolioReadPort(
      read: (value) async {
        receivedScope = value;
        return [record('legacy-project')];
      },
      readOne: (_, __) async => null,
    );
    final container = ProviderContainer(
      overrides: [
        projectPortfolioReadPortProvider.overrideWithValue(port),
        projectPortfolioReadScopeProvider.overrideWithValue(hostScope),
      ],
    );
    addTearDown(container.dispose);

    final records = await container.read(projectPortfolioRecordsProvider.future);

    expect(receivedScope, same(hostScope));
    expect(records.single.id, 'legacy-project');
  });

  test('missing host composition fails closed', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await expectLater(
      container.read(projectPortfolioRecordsProvider.future),
      throwsA(isA<StateError>()),
    );
  });

  test('single record lookup uses the atomic scope and validates identity', () async {
    ProjectStorageScope? receivedScope;
    String? receivedId;
    final hostScope = scope('single');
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
        projectPortfolioReadContextProvider.overrideWithValue(
          ProjectPortfolioReadContext(port: port, scope: hostScope),
        ),
      ],
    );
    addTearDown(container.dispose);

    final found = await container.read(
      projectPortfolioRecordProvider('project-b').future,
    );

    expect(receivedScope, same(hostScope));
    expect(receivedId, 'project-b');
    expect(found?.id, 'project-b');
  });

  test('separate host containers do not share portfolio sessions or records', () async {
    final firstPort = CallbackProjectPortfolioReadPort(
      read: (_) async => [record('tenant-a-record')],
      readOne: (_, __) async => null,
    );
    final secondPort = CallbackProjectPortfolioReadPort(
      read: (_) async => [record('tenant-b-record')],
      readOne: (_, __) async => null,
    );
    final first = ProviderContainer(
      overrides: [
        projectPortfolioReadContextProvider.overrideWithValue(
          ProjectPortfolioReadContext(port: firstPort, scope: scope('a')),
        ),
      ],
    );
    final second = ProviderContainer(
      overrides: [
        projectPortfolioReadContextProvider.overrideWithValue(
          ProjectPortfolioReadContext(port: secondPort, scope: scope('b')),
        ),
      ],
    );
    addTearDown(first.dispose);
    addTearDown(second.dispose);

    final results = await Future.wait([
      first.read(projectPortfolioRecordsProvider.future),
      second.read(projectPortfolioRecordsProvider.future),
    ]);

    expect(results[0].single.id, 'tenant-a-record');
    expect(results[1].single.id, 'tenant-b-record');
    expect(
      first.read(projectPortfolioReadSessionProvider),
      isNot(same(second.read(projectPortfolioReadSessionProvider))),
    );
  });
}
