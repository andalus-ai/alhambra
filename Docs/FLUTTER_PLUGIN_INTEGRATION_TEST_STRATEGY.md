# Flutter Plugin Native Integration Test Strategy

**Status:** Proposed test and CI strategy; not evidence that native integration
coverage currently exists.

## Purpose and scope

Alhambra's Flutter-backed adapter packages wrap upstream plugins and expose
platform-neutral contracts. Package-level `flutter test` is necessary but
cannot prove that a native plugin is registered, that a platform channel is
wired correctly, or that the operating system persists data as expected.

This strategy defines the evidence required before Alhambra claims native
support for a platform. It applies to optional adapter packages, not to
`alhambra_ui` or pure-Dart packages.

## Evidence layers

1. **Unit and contract tests** — deterministic adapter mapping, validation,
   error translation, stream behavior and disposal. Use injected plugin ports
   or supported plugin test seams. These tests run without a device.
2. **Plugin package integration tests** — exercise the adapter together with
   the actual upstream plugin implementation and its platform interface.
3. **Device/emulator tests** — launch a small host application on a real OS
   runner or emulator and exercise the native plugin registration and platform
   channel. This is the evidence required for OS-specific behavior claims.
4. **Host adoption smoke tests** — verify that a consuming host can initialize
   and dispose the adapter without relying on Alhambra's transitional host.

A passing layer does not imply that a higher layer passed.

## Adapter coverage inventory

| Adapter | Current package-level tests | Native integration evidence |
|---|---|---|
| `alhambra_data_file_local` | Temporary-directory filesystem tests; no path-provider channel exercised | Not established |
| `alhambra_data_prefs` | SharedPreferences mock implementation | Not established |
| `alhambra_data_secure` | Injected fake storage implementation | Not established |
| `alhambra_network_connectivity` | Contract assertion and in-memory fallback behavior | Not established |

This table describes the test shape currently present in the repository,
not a claim about all upstream plugin capabilities.

## Platform selection rules

Before adding a platform job for an adapter:

- Inspect the exact resolved upstream plugin version and its declared platform
  support, minimum OS versions, native toolchain requirements and known limits.
- Include only platforms supported by that upstream version and by the Alhambra
  adapter implementation.
- Distinguish compile/build validation from device-backed runtime validation.
- Use Linux runners for Android/Linux where supported, macOS runners for iOS
  and macOS, and Windows runners only when the plugin and project support it.
  A runner's availability does not establish package support.
- Record Flutter and bundled Dart versions, OS image, emulator/device image,
  plugin versions and the tested platform list with each result.

Do not create a single broad matrix that assumes all adapters share identical
platform support. Keep per-adapter platform lists explicit and independently
maintainable.

## Required scenarios

### Local file adapter

- Resolve the application documents directory through the real path-provider
  implementation.
- Upload, read back and delete a file through the adapter.
- Verify bytes and metadata, and verify that cleanup removes only the test's
  own files.
- Cover unavailable directory/provider failures without leaking absolute paths
  or sensitive file contents into logs.

### Shared preferences adapter

- Write, read, overwrite and remove a value through the real platform plugin.
- Recreate the adapter or host and verify the persisted value remains available
  for the expected platform lifecycle.
- Clear only the test application's preference namespace during cleanup.

### Secure storage adapter

- Round-trip, overwrite and delete a test secret through the real platform
  secure-storage implementation.
- Verify behavior across adapter recreation and document platform-specific
  options and limitations.
- Never print secret values, include them in assertion failure messages, or
  persist them as CI artifacts. Use disposable test data only.

### Connectivity adapter

- Verify initial state and event mapping using a controlled device/network
  transition or a supported platform-plugin test seam.
- Verify subscription cancellation and disposal.
- Do not use reachability of a public internet endpoint as a proxy for network
  connectivity; the test must distinguish transport availability from internet
  access and must not be flaky due to external services.

## CI design

- Keep fast unit/contract jobs in the existing Flutter SDK matrix.
- Add device-backed workflows as separate jobs, triggered by changes to the
  relevant adapter package, integration test host, workflow and this document.
- Use a minimal host per adapter or a shared neutral test host with explicit
  adapter selection; do not add product-specific app dependencies.
- Use deterministic test names and isolated application identifiers/data.
- Preserve logs needed to diagnose platform failures, but redact credentials,
  secure-store values, user paths and other sensitive data.
- A skipped or unavailable platform job is reported as **not run**, never as
  passed. A build-only job must be labeled build-only rather than integration.

## Incremental implementation order

1. Add an adapter-level test seam and meaningful deterministic behavior tests
   where current coverage is type-only or tests only an in-memory fallback.
2. Add the first device-backed vertical slice for SharedPreferences on one
   explicitly supported platform, including host setup, CI runner and cleanup.
3. Reuse the verified host/CI pattern for local files and secure storage,
   respecting each upstream plugin's platform support and security properties.
4. Add connectivity device tests last, with controlled state transitions rather
   than public-internet probes.
5. Expand platform coverage only after each adapter's first platform passes.

## Acceptance criteria

A native integration milestone is complete only when:

- the tested adapter and platform are named;
- the exact upstream plugin version and toolchain are recorded;
- the real plugin is registered and invoked by the host;
- setup, test and cleanup run on the target OS/device environment;
- failure and disposal behavior are covered;
- the workflow result is observed and linked; and
- unsupported or untested platforms remain explicitly listed as gaps.

Until then, describe the current matrix as package-level compatibility evidence
only.
