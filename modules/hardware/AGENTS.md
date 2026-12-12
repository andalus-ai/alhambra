# Hardware Module Instructions

These rules apply to `modules/hardware/**`. They supplement the root and
`modules/AGENTS.md` guidance.

## Current classification

This directory is a legacy source tree, not an installable hardware package.
The only nested package currently present is `ky_print_recipe/`, which is a
starter placeholder (its public library currently exposes a calculator, not a
printer integration). The host-composed reference seam is
`examples/commerce_pos_hardware_plugin/`.

## Ownership

- Device-neutral contracts and lifecycle belong in a product-neutral hardware
  capability only when they can be adopted independently by multiple hosts.
- POS-specific settings, terminal workflows and presentation remain optional
  POS contributions; they must not become dependencies of non-POS products.
- Vendor SDKs, USB/Bluetooth/network transports, discovery, pairing, platform
  permissions and credential storage belong in separately selected host/device
  adapters.
- Receipt business data and Product/Order/Payment ownership stay with their
  domain capabilities. Hardware printing accepts already-rendered output; it
  must not create a second receipt/order/product model.
- Cash drawer open operations require host-issued authorization, validation
  by the device adapter and an auditable operation. UI flags or caller-provided
  strings are not authorization.
- Scanner integrations require explicit start/stop and deterministic resource
  release. Printer operations should be idempotent by host-issued job key.

## Cross-platform delivery order

Follow [Hardware platform support strategy M2a](../../Docs/HARDWARE_PLATFORM_SUPPORT_M2A.md):
1. Android and iOS mobile adapters first.
2. Windows, macOS and Linux desktop adapters second.
3. Browser-supported Web adapters third.

This is a delivery sequence, not a claim of identical peripheral support.
Validate every capability against OS, transport, device model, vendor SDK and
permission constraints. Camera scanning, keyboard-wedge/HID input and managed
Bluetooth/USB scanner integrations are distinct capabilities. Never report a
capability as supported merely because the platform compiles.

Platform implementations must remain optional host/device adapters. The
contract package and generic plugin runtime must not acquire vendor SDK,
transport or platform-permission dependencies.

## Legacy duplicate safety

- `modules/hardware/**` and `modules/commerce/hardware/**` contain identical
  source blobs, but relative imports resolve against different parent trees.
  Files that import `product`, `hris`, supervisor providers or persistence
  must not be assumed equivalent.
- Do not move, delete, or turn either tree into a forwarding facade until the
  source dependency graph, route/deep-link references, provider registrations,
  generated code, persisted settings and actual consumers have been traced.
- Keep the legacy paths stable during the audit. Do not add new functionality
  to both copies.
- Prefer the existing host-injected ports in
  `examples/commerce_pos_hardware_plugin/` over another hardware manager,
  registry, manifest or service locator.
- Do not claim the example plugin is a production device driver: it defines
  vendor-neutral ports and a read-only status contribution; platform adapters
  are not included.

## M1c source-trace evidence

- The M1c inventory records 25 same-relative-path Dart source pairs across `modules/hardware/` and `modules/commerce/hardware/`, plus the unpaired `ky_print_recipe` package files.
- Treat this as a path inventory only. Do not claim the checkout-backed source graph, route/provider trace or persisted-settings trace is complete until the workflow artifact and manual consumer evidence are attached.
- Keep cross-boundary imports visible when filtering graph output; dependencies into Product, HRIS/approval, persistence and shared packages are migration-critical.
- A missing GitHub code-search result is not evidence that no consumer exists.

## Persistence and compatibility

- Do not treat the current Riverpod settings providers as a persistence contract. Their save methods are placeholders and inspected models do not define stable JSON codecs or persisted keys.
- Do not add storage keys or serialized fields to a shared hardware model until an owning capability and host persistence adapter are identified.
- The current receipt model and receipt-template helper are incomplete legacy business/presentation code; keep Product/Order/Payment ownership outside generic hardware.

## Validation gates

Before extracting a legacy slice:
1. Identify the canonical domain owner and all consumers on both import paths.
2. Separate portable primitives from POS UI and legacy app/provider wiring.
3. Add compatibility tests for retained import paths and route identities.
4. Verify cash drawer authorization, scanner lifecycle and print idempotency
   at the host adapter boundary.
5. Run formatter, analyzer and tests in each affected package and a host
   composition test without legacy app/global providers.
6. Run platform-specific compile/analyzer checks and device-level smoke tests
   before advertising support for a platform or peripheral.
