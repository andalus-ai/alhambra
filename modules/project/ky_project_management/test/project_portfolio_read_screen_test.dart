import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ky_project_management/project/models/project_portfolio_record.dart';
import 'package:ky_project_management/project/ports/project_portfolio_read_port.dart';
import 'package:ky_project_management/project/ports/project_snapshot_store.dart';
import 'package:ky_project_management/project/screens/project_portfolio_read_screen.dart';
import 'package:ky_project_management/project/states/project_portfolio_read_providers.dart';

ProjectPortfolioRecord _record(String id, String name) => ProjectPortfolioRecord(
  id: id,
  name: name,
  owner: 'Owner',
  client: 'Client',
  startDate: DateTime(2026, 1, 1),
  endDate: DateTime(2026, 2, 1),
  progress: 0.4,
  budgetUsed: 0.3,
  health: ProjectHealth.onTrack,
  milestones: const [],
);

final _scope = ProjectStorageScope(
  tenantId: 'tenant-a',
  workspaceId: 'workspace-a',
  principalId: 'principal-a',
);

Widget _app(ProjectPortfolioReadPort port) => ProviderScope(
  overrides: [
    projectPortfolioReadPortProvider.overrideWithValue(port),
    projectPortfolioReadScopeProvider.overrideWithValue(_scope),
  ],
  child: const MaterialApp(home: ProjectPortfolioReadScreen()),
);

void main() {
  testWidgets('renders host portfolio records and filters by search', (tester) async {
    final port = CallbackProjectPortfolioReadPort(
      read: (_) async => [_record('a', 'Alpha build'), _record('b', 'Beta rollout')],
      readOne: (_, __) async => null,
    );
    await tester.pumpWidget(_app(port));
    await tester.pumpAndSettle();

    expect(find.text('Alpha build'), findsOneWidget);
    expect(find.text('Beta rollout'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'alpha');
    await tester.pumpAndSettle();
    expect(find.text('Alpha build'), findsOneWidget);
    expect(find.text('Beta rollout'), findsNothing);
  });

  testWidgets('shows an explicit empty state for an empty host snapshot', (tester) async {
    final port = CallbackProjectPortfolioReadPort(
      read: (_) async => const [],
      readOne: (_, __) async => null,
    );
    await tester.pumpWidget(_app(port));
    await tester.pumpAndSettle();

    expect(find.text('No projects yet'), findsOneWidget);
  });

  testWidgets('shows error and retries using a fresh read session', (tester) async {
    var attempts = 0;
    final port = CallbackProjectPortfolioReadPort(
      read: (_) async {
        attempts++;
        if (attempts == 1) throw StateError('temporary failure');
        return [_record('a', 'Recovered project')];
      },
      readOne: (_, __) async => null,
    );
    await tester.pumpWidget(_app(port));
    await tester.pumpAndSettle();

    expect(find.text('Unable to load projects. Check your connection and retry.'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(attempts, 2);
    expect(find.text('Recovered project'), findsOneWidget);
  });
}
