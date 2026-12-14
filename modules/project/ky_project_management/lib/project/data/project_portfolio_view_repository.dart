import '../ports/project_snapshot_store.dart';

import '../services/project_portfolio_view_service.dart';

abstract class ProjectPortfolioViewSnapshotStore implements ProjectSnapshotStore {}

class MemoryProjectPortfolioViewSnapshotStore
    implements ProjectPortfolioViewSnapshotStore {
  Map<String, Object?>? _snapshot;

  Map<String, Object?>? get snapshot {
    final value = _snapshot;
    if (value == null) return null;

    return Map<String, Object?>.unmodifiable(value);
  }

  @override
  Future<Map<String, Object?>?> read() async {
    return snapshot;
  }

  @override
  Future<void> write(Map<String, Object?> snapshot) async {
    _snapshot = Map<String, Object?>.unmodifiable(snapshot);
  }
}

class ProjectPortfolioViewRepository {
  const ProjectPortfolioViewRepository({required this.store});

  final ProjectSnapshotStore store;

  Future<ProjectPortfolioViewPreferences> load() async {
    final snapshot = await store.read();
    if (snapshot == null) return ProjectPortfolioViewPreferences.initial;

    try {
      return ProjectPortfolioViewPreferences.fromJson(snapshot);
    } catch (_) {
      return ProjectPortfolioViewPreferences.initial;
    }
  }

  Future<void> save(ProjectPortfolioViewPreferences preferences) async {
    await store.write(preferences.toJson());
  }

  Future<void> clear() async {
    await save(ProjectPortfolioViewPreferences.initial);
  }
}

