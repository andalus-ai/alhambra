import 'package:flutter_test/flutter_test.dart';
import 'package:ky_project_management/project/ports/project_snapshot_migration.dart';
import 'package:ky_project_management/project/ports/project_snapshot_store.dart';
import 'package:ky_project_management/project/services/project_portfolio_legacy_storage_context.dart';

class MemoryStore implements ProjectSnapshotStore {
  MemoryStore([this.value]);
  Map<String, Object?>? value;
  bool failReadBack = false;
  int writes = 0;

  @override
  Future<Map<String, Object?>?> read() async =>
      failReadBack && writes > 0 ? null : value;

  @override
  Future<void> write(Map<String, Object?> snapshot) async {
    writes++;
    value = Map<String, Object?>.from(snapshot);
  }
}

class MemoryLegacySource implements ProjectLegacySnapshotSource {
  MemoryLegacySource(this.value);
  final Map<String, Object?>? value;
  int reads = 0;

  @override
  Future<Map<String, Object?>?> readLegacy(String key) async {
    reads++;
    return value;
  }
}

void main() {
  const key = ProjectLegacySnapshotKeys.createdProjects;
  final snapshot = <String, Object?>{
    'version': 1,
    'projects': [
      {'id': 'p-1', 'name': 'Project One', 'progress': 0.25},
    ],
  };

  test('copies legacy snapshot and verifies target read-back', () async {
    final source = MemoryLegacySource(snapshot);
    final target = MemoryStore();

    final result = await ProjectSnapshotMigrator(
      source: source,
      target: target,
      key: key,
    ).migrate();

    expect(result.status, ProjectSnapshotMigrationStatus.copiedAndVerified);
    expect(target.value, snapshot);
    expect(source.reads, 1);
  });

  test('retry recognizes identical target without rewriting', () async {
    final target = MemoryStore(snapshot);
    final result = await ProjectSnapshotMigrator(
      source: MemoryLegacySource(snapshot),
      target: target,
      key: key,
    ).migrate();

    expect(result.status, ProjectSnapshotMigrationStatus.alreadyPresent);
    expect(target.writes, 0);
  });

  test('does not overwrite a conflicting target', () async {
    final target = MemoryStore({'version': 2, 'projects': []});
    final result = await ProjectSnapshotMigrator(
      source: MemoryLegacySource(snapshot),
      target: target,
      key: key,
    ).migrate();

    expect(result.status, ProjectSnapshotMigrationStatus.targetConflict);
    expect(target.writes, 0);
    expect(target.value?['version'], 2);
  });

  test('missing legacy source is a no-op', () async {
    final target = MemoryStore();
    final result = await ProjectSnapshotMigrator(
      source: MemoryLegacySource(null),
      target: target,
      key: key,
    ).migrate();

    expect(result.status, ProjectSnapshotMigrationStatus.sourceMissing);
    expect(target.writes, 0);
  });

  test('failed read-back throws and leaves source untouched', () async {
    final source = MemoryLegacySource(snapshot);
    final target = MemoryStore()..failReadBack = true;

    await expectLater(
      ProjectSnapshotMigrator(
        source: source,
        target: target,
        key: key,
      ).migrate(),
      throwsA(isA<StateError>()),
    );

    expect(source.reads, 1);
    expect(target.writes, 1);
  });

  test('JSON comparison ignores map key order but checks nested values', () async {
    final target = MemoryStore({
      'projects': [
        {'name': 'Project One', 'id': 'p-1', 'progress': 0.25},
      ],
      'version': 1,
    });
    final result = await ProjectSnapshotMigrator(
      source: MemoryLegacySource(snapshot),
      target: target,
      key: key,
    ).migrate();

    expect(result.status, ProjectSnapshotMigrationStatus.alreadyPresent);
  });

  test('context exposes four stable, independently keyed stores', () async {
    final received = <String>[];
    final context = ProjectPortfolioLegacyStorageContext(
      scope: ProjectStorageScope(
        tenantId: ' tenant-a ',
        workspaceId: 'workspace-a',
        principalId: 'principal-a',
      ),
      readSnapshot: (scope, key) async {
        expect(scope.tenantId, 'tenant-a');
        received.add(key);
        return null;
      },
      writeSnapshot: (scope, key, snapshot) async {
        received.add(key);
      },
    );

    await context.createdProjectsStore.read();
    await context.portfolioViewsStore.read();
    await context.deliveryCommandViewsStore.read();
    await context.statusUpdatePreferencesStore.read();

    expect(received, ProjectLegacySnapshotKeys.all);
    expect(ProjectLegacySnapshotKeys.all.toSet().length, 4);
  });
}
