import '../ports/project_snapshot_store.dart';

import '../services/project_delivery_command_view_service.dart';

abstract class ProjectDeliveryCommandViewSnapshotStore implements ProjectSnapshotStore {}

class MemoryProjectDeliveryCommandViewSnapshotStore
    implements ProjectDeliveryCommandViewSnapshotStore {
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

class ProjectDeliveryCommandViewRepository {
  const ProjectDeliveryCommandViewRepository({required this.store});

  final ProjectSnapshotStore store;

  Future<ProjectDeliveryCommandViewPreferences> load() async {
    final snapshot = await store.read();
    if (snapshot == null) return ProjectDeliveryCommandViewPreferences.initial;

    try {
      return ProjectDeliveryCommandViewPreferences.fromJson(snapshot);
    } catch (_) {
      return ProjectDeliveryCommandViewPreferences.initial;
    }
  }

  Future<void> save(ProjectDeliveryCommandViewPreferences preferences) async {
    await store.write(preferences.toJson());
  }

  Future<void> clear() async {
    await save(ProjectDeliveryCommandViewPreferences.initial);
  }
}

