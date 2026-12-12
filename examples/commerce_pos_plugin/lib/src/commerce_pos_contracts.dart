/// Read-only operational projection for the active POS terminal.
final class POSTerminalSnapshot {
  POSTerminalSnapshot({
    required this.terminalId,
    required this.displayName,
    required this.registerLabel,
    required this.statusLabel,
    required this.canStartSale,
  }) {
    _requireText(terminalId, 'terminalId');
    _requireText(displayName, 'displayName');
    _requireText(registerLabel, 'registerLabel');
    _requireText(statusLabel, 'statusLabel');
  }

  final String terminalId;
  final String displayName;
  final String registerLabel;
  final String statusLabel;
  final bool canStartSale;
}

/// Host adapter for terminal state and POS session launch.
///
/// The host implementation composes shared Catalog, Cart, Checkout, Order,
/// Payment and inventory-availability capabilities. This port deliberately
/// does not expose their domain models or persistence.
abstract interface class POSTerminalPort {
  Future<POSTerminalSnapshot> readCurrent();

  /// Opens the host-composed sale experience for this terminal.
  ///
  /// The host must derive tenant/workspace/principal from authenticated
  /// context, check register/session permissions and enforce its own
  /// transaction invariants. The terminal ID is a selector, not authority.
  Future<void> startSale({required String terminalId});
}

void _requireText(String value, String field) {
  if (value.trim().isEmpty || value != value.trim()) {
    throw ArgumentError.value(value, field, 'Must be non-empty and trimmed.');
  }
}
