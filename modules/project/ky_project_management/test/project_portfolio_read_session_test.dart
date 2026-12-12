import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:ky_project_management/project/models/project_portfolio_record.dart';
import 'package:ky_project_management/project/ports/project_portfolio_read_port.dart';
import 'package:ky_project_management/project/ports/project_snapshot_store.dart';
import 'package:ky_project_management/project/services/project_portfolio_read_session.dart';

void main() {
  final scope = ProjectStorageScope(
    tenantId: 'tenant-a',
    workspaceId: 'workspace-a',
    principalId: 'principal-a',
  );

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

  test('starts idle and publishes an immutable loaded snapshot', () async {
    final session = ProjectPortfolioReadSession(
      scope: scope,
      port: CallbackProjectPortfolioReadPort(
        read: (_) async => [record('a')],
        readOne: (_, __) async => null,
      ),
    );

    expect(session.state.status, ProjectPortfolioReadStatus.idle);
    await session.load();

    expect(session.state.status, ProjectPortfolioReadStatus.loaded);
    expect(session.state.records.single.id, 'a');
    expect(() => session.state.records.add(record('b')), throwsUnsupportedError);
  });

  test('coalesces concurrent initial loads', () async {
    final completer = Completer<List<ProjectPortfolioRecord>>();
    var calls = 0;
    final session = ProjectPortfolioReadSession(
      scope: scope,
      port: CallbackProjectPortfolioReadPort(
        read: (_) {
          calls++;
          return completer.future;
        },
        readOne: (_, __) async => null,
      ),
    );

    final first = session.load();
    final second = session.load();
    expect(calls, 1);
    completer.complete([record('a')]);
    await Future.wait([first, second]);
    expect(session.state.records.single.id, 'a');
  });

  test('refresh replaces the current snapshot', () async {
    var version = 0;
    final session = ProjectPortfolioReadSession(
      scope: scope,
      port: CallbackProjectPortfolioReadPort(
        read: (_) async => [record('version-${++version}')],
        readOne: (_, __) async => null,
      ),
    );

    await session.load();
    await session.refresh();

    expect(session.state.records.single.id, 'version-2');
  });

  test('failed refresh retains last good records and exposes the error', () async {
    var shouldFail = false;
    final session = ProjectPortfolioReadSession(
      scope: scope,
      port: CallbackProjectPortfolioReadPort(
        read: (_) async {
          if (shouldFail) throw StateError('offline');
          return [record('a')];
        },
        readOne: (_, __) async => null,
      ),
    );

    await session.load();
    shouldFail = true;
    await expectLater(session.refresh(), throwsStateError);

    expect(session.state.status, ProjectPortfolioReadStatus.failed);
    expect(session.state.error, isA<StateError>());
    expect(session.state.records.single.id, 'a');
  });

  test('latest refresh wins when requests complete out of order', () async {
    final older = Completer<List<ProjectPortfolioRecord>>();
    final newer = Completer<List<ProjectPortfolioRecord>>();
    var calls = 0;
    final session = ProjectPortfolioReadSession(
      scope: scope,
      port: CallbackProjectPortfolioReadPort(
        read: (_) => ++calls == 1 ? older.future : newer.future,
        readOne: (_, __) async => null,
      ),
    );

    final oldRequest = session.load();
    final newRequest = session.refresh();
    newer.complete([record('new')]);
    await newRequest;
    older.complete([record('old')]);
    await oldRequest;

    expect(session.state.records.single.id, 'new');
  });

  test('single-project lookup uses the session scope and validates identity',
      () async {
    ProjectStorageScope? receivedScope;
    String? receivedId;
    final session = ProjectPortfolioReadSession(
      scope: scope,
      port: CallbackProjectPortfolioReadPort(
        read: (_) async => const [],
        readOne: (received, id) async {
          receivedScope = received;
          receivedId = id;
          return record(id);
        },
      ),
    );

    final found = await session.findById(' project-a ');
    expect(receivedScope, same(scope));
    expect(receivedId, 'project-a');
    expect(found?.id, 'project-a');
    await expectLater(session.findById(' '), throwsArgumentError);
  });
}
