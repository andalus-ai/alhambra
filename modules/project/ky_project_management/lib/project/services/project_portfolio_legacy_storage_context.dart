import '../ports/project_snapshot_store.dart';

/// Stable legacy preference keys. Keep these values unchanged while legacy
/// LocalDB data remains supported.
abstract final class ProjectLegacySnapshotKeys {
  static const createdProjects = 'project.created_portfolio.snapshot.v1';
  static const portfolioViews = 'project.portfolio_view.snapshot.v1';
  static const deliveryCommandViews =
      'project.delivery_command_view.snapshot.v1';
  static const statusUpdatePreferences =
      'project.status_update_preferences.snapshot.v1';

  static const all = <String>[
    createdProjects,
    portfolioViews,
    deliveryCommandViews,
    statusUpdatePreferences,
  ];
}

/// Host-composed scoped stores for every known Project Management snapshot.
///
/// The host supplies callbacks backed by its durable/encrypted store. The
/// callback receives the complete authenticated storage scope and stable
/// legacy key. Scope is partition metadata, not an authorization grant.
final class ProjectPortfolioLegacyStorageContext {
  ProjectPortfolioLegacyStorageContext({
    required this.scope,
    required ProjectSnapshotRead readSnapshot,
    required ProjectSnapshotWrite writeSnapshot,
  }) : createdProjectsStore = _store(
         scope,
         ProjectLegacySnapshotKeys.createdProjects,
         readSnapshot,
         writeSnapshot,
       ),
       portfolioViewsStore = _store(
         scope,
         ProjectLegacySnapshotKeys.portfolioViews,
         readSnapshot,
         writeSnapshot,
       ),
       deliveryCommandViewsStore = _store(
         scope,
         ProjectLegacySnapshotKeys.deliveryCommandViews,
         readSnapshot,
         writeSnapshot,
       ),
       statusUpdatePreferencesStore = _store(
         scope,
         ProjectLegacySnapshotKeys.statusUpdatePreferences,
         readSnapshot,
         writeSnapshot,
       );

  final ProjectStorageScope scope;
  final ProjectSnapshotStore createdProjectsStore;
  final ProjectSnapshotStore portfolioViewsStore;
  final ProjectSnapshotStore deliveryCommandViewsStore;
  final ProjectSnapshotStore statusUpdatePreferencesStore;

  static ProjectSnapshotStore _store(
    ProjectStorageScope scope,
    String key,
    ProjectSnapshotRead readSnapshot,
    ProjectSnapshotWrite writeSnapshot,
  ) {
    return CallbackProjectSnapshotStore(
      scope: scope,
      key: key,
      readSnapshot: readSnapshot,
      writeSnapshot: writeSnapshot,
    );
  }
}
