/// Trusted tenant/workspace/principal context for Cart reads.
final class CartQueryScope {
  CartQueryScope({
    required this.tenantId,
    required this.workspaceId,
    required this.principalId,
  }) {
    for (final entry in <String, String>{
      'tenantId': tenantId,
      'workspaceId': workspaceId,
      'principalId': principalId,
    }.entries) {
      if (entry.value.trim().isEmpty || entry.value != entry.value.trim()) {
        throw ArgumentError.value(
          entry.value,
          entry.key,
          'Must be a stable non-empty ID.',
        );
      }
    }
  }

  final String tenantId;
  final String workspaceId;
  final String principalId;
}
