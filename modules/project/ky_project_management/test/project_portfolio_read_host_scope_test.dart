import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ky_project_management/project/models/project_portfolio_record.dart';
import 'package:ky_project_management/project/ports/project_portfolio_read_port.dart';
import 'package:ky_project_management/project/ports/project_snapshot_store.dart';
import 'package:ky_project_management/project/states/project_portfolio_read_providers.dart';
import 'package:ky_project_management/project/widgets/project_portfolio_read_host_scope.dart';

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

  ProjectPortfolioReadContext context(
    String tenant,
    Future<List<ProjectPortfolioRecord>> Function(ProjectStorageScope) read,
  ) {
    return ProjectPortfolioReadContext(
      port: CallbackProjectPortfolioReadPort(
        read: read,
        readOne: (_, __) async => null,
      ),
      scope: scope(tenant),
    );
  }

  Widget host({
    required String revision,
    required ProjectPortfolioReadContext context,
  }) {
    return MaterialApp(
      home: ProjectPortfolioReadHostScope(
        sessionRevision: revision,
        context: context,
        child: const _PortfolioProbe(),
      ),
    );
  }

  testWidgets(
    'auth-context revision replaces the provider container and cached records',
    (tester) async {
      final oldRead = Completer<List<ProjectPortfolioRecord>>();
      final newRead = Completer<List<ProjectPortfolioRecord>>();
      ProjectStorageScope? oldScope;
      ProjectStorageScope? newScope;

      await tester.pumpWidget(
        host(
          revision: 'auth-revision-1',
          context: context('tenant-a', (value) {
            oldScope = value;
            return oldRead.future;
          }),
        ),
      );
      await tester.pump();

      expect(oldScope?.tenantId, 'tenant-a');
      expect(find.text('Loading'), findsOneWidget);

      await tester.pumpWidget(
        host(
          revision: 'auth-revision-2',
          context: context('tenant-b', (value) {
            newScope = value;
            return newRead.future;
          }),
        ),
      );
      await tester.pump();

      expect(newScope?.tenantId, 'tenant-b');
      expect(find.text('Loading'), findsOneWidget);
      expect(find.text('Project tenant-a'), findsNothing);

      newRead.complete([record('tenant-b')]);
      await tester.pumpAndSettle();
      expect(find.text('Project tenant-b'), findsOneWidget);

      // A late completion from the disposed auth context cannot replace the
      // current context's rendered result.
      oldRead.complete([record('tenant-a')]);
      await tester.pump();
      expect(find.text('Project tenant-b'), findsOneWidget);
      expect(find.text('Project tenant-a'), findsNothing);
    },
  );

  testWidgets('empty session revision is rejected', (tester) async {
    await tester.pumpWidget(
      host(
        revision: '  ',
        context: context('tenant-a', (_) async => const []),
      ),
    );

    expect(tester.takeException(), isA<ArgumentError>());
  });
}

class _PortfolioProbe extends ConsumerWidget {
  const _PortfolioProbe();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final portfolio = ref.watch(projectPortfolioRecordsProvider);
    return Scaffold(
      body: portfolio.when(
        data: (records) => Column(
          children: records.map((record) => Text(record.name)).toList(),
        ),
        error: (_, __) => const Text('Error'),
        loading: () => const Text('Loading'),
      ),
    );
  }
}
