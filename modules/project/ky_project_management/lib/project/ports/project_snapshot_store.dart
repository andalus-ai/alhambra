/// Explicit tenant/workspace/principal partition passed by the host.
///
/// This scope is not an authorization grant. The host must authorize access
/// before invoking a Project Management persistence adapter.
final class ProjectStorageScope {
  ProjectStorageScope({
    required String tenantId,
    required String workspaceId,
    required String principalId,
  }) : tenantId = _required(tenantId, 'tenantId'),
       workspaceId = _required(workspaceId, 'workspaceId'),
       principalId = _required(principalId, 'principalId');

  final String tenantId;
  final String workspaceId;
  final String principalId;

  static String _required(String value, String name) {
    final normalized = value.trim();
    if (normalized.isEmpty) {
      throw ArgumentError.value(value, name, 'must not be empty');
    }
    return normalized;
  }
}

/// Minimal host-owned persistence port for Project JSON snapshots.
abstract interface class ProjectSnapshotStore {
  Future<Map<String, Object?>?> read();
  Future<void> write(Map<String, Object?> snapshot);
}

typedef ProjectSnapshotRead = Future<Map<String, Object?>?> Function(
  ProjectStorageScope scope,
  String key,
);
typedef ProjectSnapshotWrite = Future<void> Function(
  ProjectStorageScope scope,
  String key,
  Map<String, Object?> snapshot,
);

/// Callback adapter for host databases, encrypted stores or remote storage.
final class CallbackProjectSnapshotStore implements ProjectSnapshotStore {
  CallbackProjectSnapshotStore({
    required this.scope,
    required String key,
    required this.readSnapshot,
    required this.writeSnapshot,
  }) : key = _requiredKey(key);

  final ProjectStorageScope scope;
  final String key;
  final ProjectSnapshotRead readSnapshot;
  final ProjectSnapshotWrite writeSnapshot;

  static String _requiredKey(String value) {
    final normalized = value.trim();
    if (normalized.isEmpty) {
      throw ArgumentError.value(value, 'key', 'must not be empty');
    }
    return normalized;
  }

  @override
  Future<Map<String, Object?>?> read() => readSnapshot(scope, key);

  @override
  Future<void> write(Map<String, Object?> snapshot) =>
      writeSnapshot(scope, key, Map<String, Object?>.unmodifiable(snapshot));
}
