import '../ports/project_snapshot_store.dart';

/// Host-owned persistence boundary for the legacy Project portfolio workflows.
///
/// It keeps created-project records and portfolio-view preferences on separate
/// versioned keys while partitioning both by one trusted tenant/workspace/
/// principal scope. It does not provide authorization, encryption, durability,
/// transactions or cross-process concurrency.
final class ProjectPortfolioLegacyStorageContext {
  ProjectPortfolioLegacyStorageContext({
    required this.scope,
    required ProjectSnapshotRead readSnapshot,
    required ProjectSnapshotWrite writeSnapshot,
  }) : _readSnapshot = readSnapshot,
       _writeSnapshot = writeSnapshot;

  static const createdProjectsKey = 'project.created_portfolio.snapshot.v1';
  static const viewPreferencesKey = 'project.portfolio_view.snapshot.v1';

  final ProjectStorageScope scope;
  final ProjectSnapshotRead _readSnapshot;
  final ProjectSnapshotWrite _writeSnapshot;

  ProjectSnapshotStore _store(String key) => CallbackProjectSnapshotStore(
    scope: scope,
    key: key,
    readSnapshot: _readSnapshot,
    writeSnapshot: _writeSnapshot,
  );

  /// Store for the existing project create/edit snapshot contract.
  ProjectSnapshotStore get createdProjectsStore =>
      _store(createdProjectsKey);

  /// Store for the existing portfolio saved-view preference contract.
  ProjectSnapshotStore get viewPreferencesStore =>
      _store(viewPreferencesKey);
}
