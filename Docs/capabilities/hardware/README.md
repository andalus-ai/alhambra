# Hardware and device integration

**Owner:** optional host-injected hardware ports and device-specific adapters.

Legacy hardware UI and drivers must not become mandatory dependencies of Commerce, POS or the neutral UI foundation.

- [Hardware module guide](../../../modules/hardware/README.md)

## Ownership and architecture

- [POS mobile barcode scanner M2](POS_MOBILE_BARCODE_SCANNER_M2.md)
- [POS mobile host validation M2c](POS_MOBILE_HOST_VALIDATION_M2C.md)
- [POS mobile scanner lifecycle race hardening M2d](POS_MOBILE_SCANNER_LIFECYCLE_M2D.md)
- [POS mobile scanner lifecycle generation fencing M2f](POS_MOBILE_SCANNER_LIFECYCLE_GENERATION_M2F.md)
- [POS mobile physical-device release gate M2e](POS_MOBILE_DEVICE_RELEASE_GATE_M2E.md)
- [Hardware module consolidation](../../HARDWARE_MODULE_CONSOLIDATION_M1B.md)
- [Hardware source trace](../../HARDWARE_SOURCE_TRACE_M1C.md)
- [Hardware source graph findings](../../HARDWARE_SOURCE_GRAPH_M1C2.md)
- [Hardware compatibility and consumer trace](../../HARDWARE_COMPATIBILITY_TRACE_M1D.md)
- [Commerce hardware ownership rules](../../../modules/commerce/AGENTS.md)
- [Capability map](../README.md)
- [POS mobile host composition replacement race M2g](POS_MOBILE_HOST_COMPOSITION_SWAP_M2G.md)
- [POS mobile adapter teardown race M2h](POS_MOBILE_ADAPTER_TEARDOWN_RACE_M2H.md)
- [POS mobile CI remediation M2i](POS_MOBILE_CI_REMEDIATION_M2I.md)
- [POS mobile scanner stream recovery M2j](POS_MOBILE_SCANNER_STREAM_RECOVERY_M2J.md)
- [POS mobile camera interruption and permission recovery M2k](POS_MOBILE_CAMERA_INTERRUPTION_RECOVERY_M2K.md)

## Optional implementations

- [POS hardware contracts](../../../examples/commerce_pos_hardware_plugin/README.md)
- [POS mobile camera scanner adapter](../../../examples/commerce_pos_hardware_mobile_adapter/README.md)

The mobile adapter currently targets Android and iOS. Desktop and Web adapters
remain separate milestones; upstream plugin platform support is not evidence
that Alhambra has validated those targets.
