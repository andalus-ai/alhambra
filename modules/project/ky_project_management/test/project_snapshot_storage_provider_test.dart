import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ky_project_management/project/data/project_created_portfolio_repository.dart';
import 'package:ky_project_management/project/data/project_delivery_command_view_repository.dart';
import 'package:ky_project_management/project/data/project_portfolio_view_repository.dart';
import 'package:ky_project_management/project/data/project_status_update_preferences_repository.dart';
import 'package:ky_project_management/project/services/project_portfolio_legacy_storage_context.dart';
import 'package:ky_project_management/project/states/project_delivery_command_provider.dart';
import 'package:ky_project_management/project/states/project_portfolio_provider.dart';
import 'package:ky_project_management/project/states/project_snapshot_storage_providers.dart';
import 'package:ky_project_management/project/states/project_status_update_provider.dart';

ProjectPortfolioLegacyStorageContext _context() {
  return ProjectPortfolioLegacyStorageContext(
    scope: ProjectStorageScope(
      tenantId: 'tenant-a',
      workspaceId: 'workspace-a',
      principalId: 'principal-a',
    ),
    readSnapshot: (scope, key) async => null,
    writeSnapshot: (scope, key, snapshot) async {},
  );
}

void main() {
  test('one host context binds all four legacy repositories', () {
    final context = _context();
    final container = ProviderContainer(
      overrides: [
        projectSnapshotStorageContextProvider.overrideWithValue(context),
      ],
    );
    addTearDown(container.dispose);

    expect(
      identical(
        container.read(projectCreatedPortfolioRepositoryProvider).store,
        context.createdProjectsStore,
      ),
      isTrue,
    );
    expect(
      identical(
        container.read(projectPortfolioViewRepositoryProvider).store,
        context.portfolioViewsStore,
      ),
      isTrue,
    );
    expect(
      identical(
        container.read(projectDeliveryCommandViewRepositoryProvider).store,
        context.deliveryCommandViewsStore,
      ),
      isTrue,
    );
    expect(
      identical(
        container.read(projectStatusUpdatePreferencesRepositoryProvider).store,
        context.statusUpdatePreferencesStore,
      ),
      isTrue,
    );
  });

  test('legacy hosts retain LocalDB fallback when no context is supplied', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(
      container.read(projectCreatedPortfolioRepositoryProvider).store,
      isA<LocalDbProjectCreatedPortfolioSnapshotStore>(),
    );
    expect(
      container.read(projectPortfolioViewRepositoryProvider).store,
      isA<LocalDbProjectPortfolioViewSnapshotStore>(),
    );
    expect(
      container.read(projectDeliveryCommandViewRepositoryProvider).store,
      isA<LocalDbProjectDeliveryCommandViewSnapshotStore>(),
    );
    expect(
      container.read(projectStatusUpdatePreferencesRepositoryProvider).store,
      isA<LocalDbProjectStatusUpdatePreferencesSnapshotStore>(),
    );
  });
}
