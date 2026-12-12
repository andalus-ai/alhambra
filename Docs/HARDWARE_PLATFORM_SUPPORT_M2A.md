# Hardware platform support strategy M2a

## Decision

Alhambra hardware integrations must be cross-platform by architecture, delivered in this order:

1. **Mobile first:** Android and iOS.
2. **Desktop second:** Windows, macOS and Linux.
3. **Web third:** supported browser APIs and browser permission constraints.

This is a delivery sequence, not a restriction on the eventual platform matrix. A host may ship only the adapters it can support and validate.

## Existing boundary

The current `examples/commerce_pos_hardware_plugin/` package defines vendor-neutral POS ports:

- `POSBarcodeScannerPort` with scan stream and explicit start/stop.
- `POSReceiptPrinterPort` with host-issued print idempotency key.
- `POSCashDrawerPort` with host-issued approval reference.
- `POSHardwareStatusPort` as a read-only status projection.

The package intentionally has no native device implementation. The example is a contract seam, not a production driver. Do not add platform SDKs to the plugin contract package or the neutral UI/plugin runtime.

## Platform matrix and scope

| Capability | Android | iOS | Windows | macOS | Linux | Web |
|---|---|---|---|---|---|---|
| Camera barcode scanning | M2 mobile | M2 mobile | M3 evaluation | M3 evaluation | M3 evaluation | M4 browser API |
| External scanner as keyboard/HID input | M2 mobile validation | M2 mobile validation | M3 | M3 | M3 | M4 browser input |
| Vendor Bluetooth/USB scanner SDK | M2 only where a supported SDK/device is selected | M2 only where a supported SDK/device is selected | M3 | M3 | M3 | Not assumed; browser/device API dependent |
| Receipt printing | M2 capability assessment; do not promise generic USB support | M2 capability assessment; do not promise generic USB support | M3 | M3 | M3 | M4 browser/OS print flow |
| Cash drawer | M2 only through a supported printer/device transport and validated host authorization | M2 only through a supported printer/device transport and validated host authorization | M3 | M3 | M3 | Not assumed; browser cannot directly access arbitrary devices |
| Device discovery/pairing | Per adapter | Per adapter | Per adapter | Per adapter | Per adapter | Browser permission/device selection model |

The table is a roadmap and validation matrix, not a claim that every peripheral or transport is available on every OS. Hardware compatibility depends on device model, OS version, vendor SDK, transport, permissions and deployment mode.

## M2 mobile implementation boundaries

The first implementation slice targets Android and iOS only.

- Keep the existing `POSBarcodeScannerPort` as the POS-facing contract.
- Add a separately selected mobile adapter package; it may depend on a camera scanning plugin and platform SDKs, but the contract package must not.
- Treat camera scanning and external HID/Bluetooth/USB scanners as distinct input sources. A keyboard-wedge scanner may deliver keystrokes without exposing device identity or lifecycle; do not misrepresent it as a fully managed scanner.
- The host owns permission UX, app lifecycle coordination, tenant/terminal scope and adapter selection.
- The adapter owns camera/device resource acquisition, start/stop idempotency, event normalization, error translation and deterministic disposal.
- Do not start camera capture during plugin discovery, negotiation, construction or activation. Start only after an explicit host/user workflow decision.
- Handle permission denied, permanently denied/restricted, camera unavailable/in-use, unsupported format, stream interruption, background/foreground transitions and disposal.
- Do not persist camera frames or scanned values unless a separate host-owned business workflow explicitly requires it.
- Keep barcode payloads out of diagnostic logs by default.

## Contract evolution gates

Before a production adapter is introduced, test whether the current port can express the needed behavior. Prefer additive, source-compatible evolution for:

- capability discovery (camera, external input, supported symbologies, torch, device selection);
- explicit lifecycle state and typed failures;
- permission/readiness distinctions without making the plugin itself request permissions;
- deterministic stop/dispose and safe repeated start/stop;
- timestamp/source metadata where it can be obtained honestly.

Do not add fields that imply guarantees the underlying platform cannot provide. Keep optional features explicit and distinguish unsupported from temporarily unavailable.

## M2 validation requirements

- Android and iOS compile/analyze checks using the repository's supported Flutter SDK.
- Unit tests for lifecycle transitions, repeated start/stop, stream errors, cancellation and disposal.
- Adapter tests for permission denial, unavailable camera, background/foreground and resource contention.
- Host composition test proving no device permission prompt or camera access occurs until explicitly requested.
- Device-level smoke tests on at least one Android device and one iOS device before claiming camera scanning works.
- Verify that scanning can be omitted entirely in a product profile with no hardware plugin.
- Do not claim physical scanner/printer/cash-drawer compatibility based only on camera scanning tests.

## Later milestones

- **M2:** Android/iOS camera scanner adapter and explicit external-scanner input strategy.
- **M3:** desktop adapter evaluation and implementation, platform by platform; document transport/device limitations.
- **M4:** web adapter evaluation and implementation using browser-supported APIs; include secure-context, permission, browser and device limitations.
- **M5:** printer and cash-drawer adapters by validated device/transport combinations, with host authorization and idempotency guarantees.
- **M6:** compatibility matrix, integration test harness and supported-device documentation.

## Non-goals

- No second plugin manager, device registry, service locator or lifecycle coordinator.
- No mandatory hardware dependency in Alhambra UI, plugin API/runtime or non-POS profiles.
- No generic promise that USB, Bluetooth, serial, camera or printer hardware behaves identically across platforms.
- No migration or deletion of legacy hardware trees as part of this platform strategy.
