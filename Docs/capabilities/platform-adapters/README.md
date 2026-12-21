# Platform adapters and SDK compatibility

**Owner:** neutral contracts remain in pure-Dart foundation packages; optional
platform/transport adapters implement those contracts; application hosts select
and configure concrete implementations.

Keep the layers separate:

- Contracts: `alhambra_data`, `alhambra_network`, `alhambra_core`.
- Pure-Dart implementations: SQLite, Sembast and Dio adapters.
- Flutter/native adapters: filesystem, preferences, secure storage, sqflite
  and connectivity.
- Capability-specific adapters remain owned by their capability; hosts own
  platform configuration, lifecycle, backup and recovery.

## Compatibility and adoption evidence

- [Platform adapter ownership and compatibility matrix M7](PLATFORM_ADAPTER_OWNERSHIP_COMPATIBILITY_M7.md) — package ownership, declared SDK boundaries, platform claim rules and native verification gaps.
- [Adapter integration and host adoption audit M8](ADAPTER_INTEGRATION_HOST_ADOPTION_AUDIT_M8.md) — compares package docs, CI/native evidence and actual starter-host composition; records missing docs and adoption gates.
- [Flutter SDK compatibility](../../FLUTTER_UI_SDK_COMPATIBILITY.md)
- [Native plugin integration strategy](../../FLUTTER_PLUGIN_INTEGRATION_TEST_STRATEGY.md)
- [Minimum Dart SDK compatibility](../../MINIMUM_DART_SDK_COMPATIBILITY.md)
- [Package API compatibility governance](../../PACKAGE_API_COMPATIBILITY_GOVERNANCE.md)
- [Hardware and device integration](../hardware/README.md)
- [Capability map](../README.md)

A package manifest, successful Dart compilation, FFI test, upstream plugin
platform list or workflow definition is not by itself proof of native support.
Likewise, package-level tests do not prove that a consuming host configures and
manages the adapter correctly. Record exact SDK, OS runner/device and CI run
for every verified claim.
