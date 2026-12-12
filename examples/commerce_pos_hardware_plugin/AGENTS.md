# Commerce POS Hardware Plugin Instructions

- Keep vendor SDKs and platform transport implementations outside this package.
- All device integrations are optional host-injected ports.
- Keep the status projection read-only and immutable.
- Never expose cash drawer open as an unauthenticated UI action.
- The host derives tenant/workspace/principal from trusted authentication.
- Cash drawer adapters must validate host-issued approval references and audit
  operations; a string supplied by UI is not authorization.
- Printer adapters should enforce idempotency using the print job key.
- Scanner adapters must support explicit start/stop and release resources.
- Deliver platform adapters in order: Android/iOS first, Windows/macOS/Linux
  second, Web third. Follow `Docs/HARDWARE_PLATFORM_SUPPORT_M2A.md`.
- Camera scanning, keyboard-wedge/HID input and managed Bluetooth/USB scanner
  integrations are separate capabilities; do not imply that one proves another.
- Do not request permissions or acquire device resources during plugin
  discovery, negotiation, construction or activation. Start only after an
  explicit host/user workflow decision.
- The host owns permission UX, app lifecycle, tenant/terminal scope and adapter
  selection. The adapter owns device resources, lifecycle and error translation.
- Do not import legacy Riverpod, GoRouter, ky_core, or database entities.
- Do not migrate legacy hardware screens until consumer and compatibility
  audits are complete.
