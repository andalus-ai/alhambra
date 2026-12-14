import '../ports/project_snapshot_store.dart';

import '../services/project_status_update_preferences_service.dart';

abstract class ProjectStatusUpdatePreferencesSnapshotStore implements ProjectSnapshotStore {}

class MemoryProjectStatusUpdatePreferencesSnapshotStore
    implements ProjectStatusUpdatePreferencesSnapshotStore {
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

class ProjectStatusUpdatePreferencesRepository {
  const ProjectStatusUpdatePreferencesRepository({required this.store});

  final ProjectSnapshotStore store;

  Future<ProjectStatusUpdatePreferences> load() async {
    final snapshot = await store.read();
    if (snapshot == null) return ProjectStatusUpdatePreferences.initial;

    try {
      return ProjectStatusUpdatePreferences.fromJson(snapshot);
    } catch (_) {
      return ProjectStatusUpdatePreferences.initial;
    }
  }

  Future<void> save(ProjectStatusUpdatePreferences preferences) async {
    await store.write(preferences.toJson());
  }

  Future<void> clear() async {
    await save(ProjectStatusUpdatePreferences.initial);
  }
}

