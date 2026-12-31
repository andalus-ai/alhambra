/// Trusted scope supplied by host composition, never by caller DTOs.
final class CartExecutionScope {
  CartExecutionScope({
    required this.tenantId,
    required this.workspaceId,
    required this.principalId,
  }) {
    for (final e in <String, String>{
      'tenantId': tenantId, 'workspaceId': workspaceId,
      'principalId': principalId,
    }.entries) {
      if (e.value.trim().isEmpty || e.value != e.value.trim()) {
        throw ArgumentError.value(e.value, e.key, 'Must be a stable ID.');
      }
    }
  }
  final String tenantId;
  final String workspaceId;
  final String principalId;
}

/// Collision-resistant IDs are supplied by the host.
abstract interface class CartIdGenerator {
  String nextId(String purpose);
}
