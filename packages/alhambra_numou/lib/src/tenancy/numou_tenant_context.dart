/// Non-authoritative UI metadata for the tenant currently selected in the app.
///
/// [tenantId] is useful for display, navigation and cache partitioning only.
/// It is never sent as proof of membership or authorization. Numou's
/// tenant-bound access credential remains the authority for API requests.
final class NumouTenantContext {
  NumouTenantContext({
    required this.tenantId,
    required this.activatedAt,
    this.displayName,
  }) {
    if (tenantId.trim().isEmpty) {
      throw ArgumentError.value(tenantId, 'tenantId', 'Must not be empty.');
    }
    if (displayName != null && displayName!.trim().isEmpty) {
      throw ArgumentError.value(displayName, 'displayName', 'Must be null or non-empty.');
    }
  }

  final String tenantId;
  final String? displayName;
  final DateTime activatedAt;

  @override
  String toString() =>
      'NumouTenantContext(tenantId: $tenantId, displayName: $displayName)';
}
