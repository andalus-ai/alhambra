/// Device category is deliberately independent of vendor SDKs.
abstract final class POSHardwareDeviceTypes {
  static const barcodeScanner = 'barcode_scanner';
  static const receiptPrinter = 'receipt_printer';
  static const cashDrawer = 'cash_drawer';
}

/// Immutable, presentation-only device status returned by the host.
final class POSHardwareDeviceSnapshot {
  POSHardwareDeviceSnapshot({
    required this.deviceId,
    required this.deviceType,
    required this.displayName,
    required this.statusLabel,
    required this.available,
  }) {
    _requireText(deviceId, 'deviceId');
    _requireText(deviceType, 'deviceType');
    _requireText(displayName, 'displayName');
    _requireText(statusLabel, 'statusLabel');
  }

  final String deviceId;
  final String deviceType;
  final String displayName;
  final String statusLabel;
  final bool available;
}

/// Read-only host projection for the optional devices configured for a POS.
abstract interface class POSHardwareStatusPort {
  Future<List<POSHardwareDeviceSnapshot>> readDevices();
}

/// Vendor-neutral barcode scan event.
final class POSBarcodeScan {
  POSBarcodeScan({
    required this.value,
    required this.symbology,
    required this.scannedAt,
  }) {
    if (value.trim().isEmpty) {
      throw ArgumentError.value(value, 'value', 'Must not be empty.');
    }
    _requireText(symbology, 'symbology');
  }

  final String value;
  final String symbology;
  final DateTime scannedAt;
}

/// Adapter implemented by a host/device integration, not by the POS plugin.
abstract interface class POSBarcodeScannerPort {
  Stream<POSBarcodeScan> get scans;
  Future<void> start();
  Future<void> stop();
}

/// Idempotent, already-rendered receipt content for a printer adapter.
final class POSReceiptPrintJob {
  POSReceiptPrintJob({
    required this.idempotencyKey,
    required Iterable<String> lines,
  }) : lines = List.unmodifiable(lines) {
    _requireText(idempotencyKey, 'idempotencyKey');
    if (this.lines.isEmpty || this.lines.any((line) => line.trim().isEmpty)) {
      throw ArgumentError.value(lines, 'lines', 'Must contain non-empty lines.');
    }
  }

  final String idempotencyKey;
  final List<String> lines;
}

abstract interface class POSReceiptPrinterPort {
  Future<void> print(POSReceiptPrintJob job);
}

/// Cash-drawer operations require an approval reference minted by the trusted
/// host. The adapter must validate it; a string from a plugin UI is not proof.
final class POSCashDrawerOpenCommand {
  POSCashDrawerOpenCommand({
    required this.operationId,
    required this.approvalReference,
  }) {
    _requireText(operationId, 'operationId');
    _requireText(approvalReference, 'approvalReference');
  }

  final String operationId;
  final String approvalReference;
}

abstract interface class POSCashDrawerPort {
  Future<void> open(POSCashDrawerOpenCommand command);
}

/// All device adapters are optional. A POS host can compose only the devices
/// available on a given platform/terminal.
final class POSHardwareAdapters {
  const POSHardwareAdapters({
    this.barcodeScanner,
    this.receiptPrinter,
    this.cashDrawer,
  });

  final POSBarcodeScannerPort? barcodeScanner;
  final POSReceiptPrinterPort? receiptPrinter;
  final POSCashDrawerPort? cashDrawer;
}

void _requireText(String value, String field) {
  if (value.trim().isEmpty || value != value.trim()) {
    throw ArgumentError.value(value, field, 'Must be non-empty and trimmed.');
  }
}
