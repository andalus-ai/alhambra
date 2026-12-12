# Commerce POS Hardware Plugin

Optional, vendor-neutral hardware contracts for POS hosts.

## Included ports

- POSBarcodeScannerPort: barcode scan stream with explicit start/stop.
- POSReceiptPrinterPort: print already-rendered receipt lines with an idempotency key.
- POSCashDrawerPort: open operation requiring a host-issued approval reference.
- POSHardwareStatusPort: read-only device status projection used by this plugin's view.

All adapters are optional. A host can provide only the device integrations
available for a particular platform and terminal. Vendor SDKs, USB/Bluetooth/
network transports, device discovery, pairing, credential storage and platform
permissions belong in separate host/device adapters.

## Security and reliability

The plugin view is read-only; it does not expose device operations as casual
buttons. The host must authorize scanner/printer/device access in the current
tenant and terminal scope. Cash drawer adapters must validate the approval
reference against trusted supervisor authorization and make the operation
auditable. Printing adapters should deduplicate by the job idempotency key.

Do not pass tenant IDs, principal IDs, credentials, raw approval tokens or
permission flags from plugin UI input. Do not assume that a configured device
is reachable or ready solely because it appears in a settings record.

This package does not import vendor SDKs, legacy Riverpod providers, GoRouter,
ky_core, or persistence. It does not claim to sandbox compiled plugin code.
