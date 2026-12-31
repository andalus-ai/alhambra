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

## Package guides

- [SharedPreferences KeyValueStore adapter](../../../packages/alhambra_data_prefs/README.md) — string-only preferences storage and host-owned key/scope policy.
- [Local filesystem FileStore adapter](../../../packages/alhambra_data_file_local/README.md) — documents-directory file storage, trusted reference handling and filesystem limits.
- [Transport-neutral network contracts](../../../packages/alhambra_network/README.md) — pure-Dart client, request, response, interceptor and retry contracts.
- [Dio network and SSE adapter](../../../packages/alhambra_network_dio/README.md) — optional Dio transport composition, retry/idempotency and stream lifecycle.
- [Connectivity monitor adapter](../../../packages/alhambra_network_connectivity/README.md) — connectivity signal mapping, advisory semantics and disposal.

## Compatibility and adoption evidence

- [Native adapter verification M10](ADAPTER_NATIVE_VERIFICATION_M10.md) — deterministic connectivity contract tests, Android plugin smoke coverage and explicit native evidence gates.

- [Adapter package documentation completion M9](ADAPTER_PACKAGE_DOCUMENTATION_COMPLETION_M9.md) — source-backed public API, host responsibilities, limitations and focused verification commands for the five packages above.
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
