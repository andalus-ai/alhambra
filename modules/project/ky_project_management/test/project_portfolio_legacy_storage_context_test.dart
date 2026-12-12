import 'package:flutter_test/flutter_test.dart';
import 'package:ky_project_management/project/ports/project_snapshot_store.dart';
import 'package:ky_project_management/project/services/project_portfolio_legacy_storage_context.dart';

void main() {
  ProjectStorageScope scope({
    String tenant = 'tenant-a',
    String workspace = 'workspace-a',
    String principal = 'principal-a',
  }) => ProjectStorageScope(
    tenantId: tenant,
    workspaceId: workspace,
    principalId: principal,
  );

  String partition(ProjectStorageScope scope, String key) =>
      '${scope.tenantId}/${scope.workspaceId}/${scope.principalId}/$key';

  test('created projects and saved views use separate stable keys', () async {
    final writes = <String, Map<String, Object?>>{};
    final reads = <String>[];
    final context = ProjectPortfolioLegacyStorageContext(
      scope: scope(),
      readSnapshot: (scope, key) async {
        reads.add(key);
        return writes[partition(scope, key)];
      },
      writeSnapshot: (scope, key, snapshot) async {
        writes[partition(scope, key)] = snapshot;
      },
    );

    await context.createdProjectsStore.write({'version': 1, 'projects': []});
    await context.viewPreferencesStore.write({'query': 'release'});

    expect(
      writes.keys,
      contains(
        partition(
          scope(),
          ProjectPortfolioLegacyStorageContext.createdProjectsKey,
        ),
      ),
    );
    expect(
      writes.keys,
      contains(
        partition(
          scope(),
          ProjectPortfolioLegacyStorageContext.viewPreferencesKey,
        ),
      ),
    );
    expect(writes.length, 2);

    await context.createdProjectsStore.read();
    await context.viewPreferencesStore.read();
    expect(reads, [
      ProjectPortfolioLegacyStorageContext.createdProjectsKey,
      ProjectPortfolioLegacyStorageContext.viewPreferencesKey,
    ]);
  });

  test('tenant partition does not share snapshots', () async {
    final writes = <String, Map<String, Object?>>{};
    ProjectPortfolioLegacyStorageContext create(String tenant) =>
        ProjectPortfolioLegacyStorageContext(
          scope: scope(
            tenant: tenant,
            workspace: 'workspace-$tenant',
            principal: 'principal-$tenant',
          ),
          readSnapshot: (scope, key) async => writes[partition(scope, key)],
          writeSnapshot: (scope, key, snapshot) async {
            writes[partition(scope, key)] = snapshot;
          },
        );

    final tenantA = create('tenant-a');
    final tenantB = create('tenant-b');

    await tenantA.viewPreferencesStore.write({'query': 'alpha'});
    await tenantB.viewPreferencesStore.write({'query': 'private tenant B'});

    expect(
      (await tenantA.viewPreferencesStore.read())?['query'],
      'alpha',
    );
    expect(
      (await tenantB.viewPreferencesStore.read())?['query'],
      'private tenant B',
    );
    expect(writes.length, 2);
  });

  test('workspace and principal are also part of the storage partition',
      () async {
    final writes = <String, Map<String, Object?>>{};
    ProjectPortfolioLegacyStorageContext create(ProjectStorageScope value) =>
        ProjectPortfolioLegacyStorageContext(
          scope: value,
          readSnapshot: (scope, key) async => writes[partition(scope, key)],
          writeSnapshot: (scope, key, snapshot) async {
            writes[partition(scope, key)] = snapshot;
          },
        );

    final first = create(scope());
    final otherWorkspace = create(scope(workspace: 'workspace-b'));
    final otherPrincipal = create(scope(principal: 'principal-b'));

    await first.viewPreferencesStore.write({'query': 'first'});
    await otherWorkspace.viewPreferencesStore.write({'query': 'workspace'});
    await otherPrincipal.viewPreferencesStore.write({'query': 'principal'});

    expect((await first.viewPreferencesStore.read())?['query'], 'first');
    expect(
      (await otherWorkspace.viewPreferencesStore.read())?['query'],
      'workspace',
    );
    expect(
      (await otherPrincipal.viewPreferencesStore.read())?['query'],
      'principal',
    );
    expect(writes.length, 3);
  });

  test('host callback receives normalized scope and immutable snapshot', () async {
    ProjectStorageScope? receivedScope;
    String? receivedKey;
    Map<String, Object?>? receivedSnapshot;
    final context = ProjectPortfolioLegacyStorageContext(
      scope: scope(tenant: ' tenant-a '),
      readSnapshot: (scope, key) async {
        receivedScope = scope;
        receivedKey = key;
        return null;
      },
      writeSnapshot: (scope, key, snapshot) async {
        receivedScope = scope;
        receivedKey = key;
        receivedSnapshot = snapshot;
      },
    );

    final mutable = <String, Object?>{'version': 1};
    await context.createdProjectsStore.write(mutable);
    mutable['version'] = 2;

    expect(receivedScope?.tenantId, 'tenant-a');
    expect(
      receivedKey,
      ProjectPortfolioLegacyStorageContext.createdProjectsKey,
    );
    expect(receivedSnapshot, {'version': 1});
    expect(
      () => receivedSnapshot!['version'] = 3,
      throwsUnsupportedError,
    );
  });

  test('blank host scope is rejected', () {
    expect(
      () => ProjectPortfolioLegacyStorageContext(
        scope: scope(tenant: ' '),
        readSnapshot: (_, __) async => null,
        writeSnapshot: (_, __, ___) async {},
      ),
      throwsArgumentError,
    );
  });
}
