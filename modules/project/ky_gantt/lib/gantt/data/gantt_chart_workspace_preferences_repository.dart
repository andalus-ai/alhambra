import '../services/gantt_chart_workspace_preferences_service.dart';

/// Host-neutral snapshot storage for Gantt workspace preferences.
abstract class GanttChartWorkspacePreferencesSnapshotStore {
  Future<Map<String, Object?>?> read();

  Future<void> write(Map<String, Object?> snapshot);
}

/// In-memory default for previews, tests, and hosts that do not persist
/// preferences. Production hosts should override the store provider with
/// their own secure, tenant-aware preference implementation.
class MemoryGanttChartWorkspacePreferencesSnapshotStore
    implements GanttChartWorkspacePreferencesSnapshotStore {
  Map<String, Object?>? _snapshot;

  Map<String, Object?>? get snapshot {
    final value = _snapshot;
    if (value == null) return null;
    return Map<String, Object?>.unmodifiable(value);
  }

  @override
  Future<Map<String, Object?>?> read() async => snapshot;

  @override
  Future<void> write(Map<String, Object?> snapshot) async {
    _snapshot = Map<String, Object?>.unmodifiable(snapshot);
  }
}

class GanttChartWorkspacePreferencesRepository {
  const GanttChartWorkspacePreferencesRepository({required this.store});

  final GanttChartWorkspacePreferencesSnapshotStore store;

  Future<GanttChartWorkspacePreferences> load() async {
    final snapshot = await store.read();
    if (snapshot == null) return GanttChartWorkspacePreferences.initial;
    try {
      return GanttChartWorkspacePreferences.fromJson(snapshot);
    } catch (_) {
      return GanttChartWorkspacePreferences.initial;
    }
  }

  Future<void> save(GanttChartWorkspacePreferences preferences) async {
    await store.write(preferences.toJson());
  }

  Future<void> clear() async {
    await save(GanttChartWorkspacePreferences.initial);
  }
}
