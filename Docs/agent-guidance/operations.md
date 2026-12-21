# Operations, compatibility and release guidance

## CI and architecture gates

- Validate package/module registration with `python scripts/architecture/check_package_catalog.py`; the `Package and module catalog` workflow runs this check for relevant pull requests and pushes to `main`.
- This gate proves manifest-path parity and source-only registry structure only. It does not prove ownership correctness, dependency closure, plugin readiness, runtime reachability or Markdown link validity.

- Keep architecture checkers enabled. Never remove or broadly weaken a rule to make CI green.
- The exact-signature migration baseline at `scripts/architecture/package_architecture_baseline.json` is temporary debt tracking, not an exemption policy.
- New issue signatures fail CI. When an issue is fixed, remove its stale signature in the same change; stale entries are intentionally reported as failures.
- Never add a baseline signature solely to silence CI. Fix the owning package or obtain explicit architecture review with a documented, narrowly scoped migration decision.
- Prefer fixing imports and dependency declarations in the owning package; do not create central dependency shims or duplicate capability packages.
- Run `python scripts/architecture/check_packages.py --strict` for a full zero-debt audit. Normal CI may use the baseline-aware gate until the baseline is empty.
- The source dependency graph scanner and package-boundary checker are audit tools, not deletion authorization. Scanner output and exact-content hashes never prove semantic equivalence.

## Root host dependency hygiene

Treat `alhambra/` as a transitional host. Every local path dependency must resolve to a checked-in package manifest inside this repository and be justified by an actual import or generated-code contract. Never commit path dependencies to absent, planned, sibling-checkout or machine-specific package directories. Optional capabilities remain optional and are composed through existing plugin contracts.

When removing an obsolete dependency, prune its exact architecture-baseline signature in the same change. Do not create replacement stubs or central shims merely to satisfy package resolution.

## Platform evidence

- Validate each adapter on every platform it claims to support.
- Dart VM mocks and browser unit tests do not prove native disk durability, browser refresh recovery or cross-process atomicity.
- Keep plugin-host starter platform claims separate from an adapter's platform support.
- For `alhambra_data_secure`, validate the actual Numou tenant envelope through `FlutterSecureStoreAdapter` on Android Keystore and iOS Keychain using the native integration harness under `.github/integration_tests/alhambra_data_secure/`.
- The native harness verifies persistence after external host-process termination and relaunch, then removes its namespaced test record.
- Fake-backed tests and adapter recreation alone do not establish native persistence. Device-lock accessibility, reinstall and backup/restore are separate claims and must not be marked passed unless explicitly tested.
- Never print test secret values, include them in assertion diagnostics or upload secure-store contents as CI artifacts.

## Compatibility and release

- Verify package API and minimum SDK compatibility against the locked toolchain and declared support matrix.
- Validate exact upstream plugin API/options and migration behavior before upgrading platform plugins.
- Keep supported Dart/Flutter ranges, platform support, publication policy and test evidence explicit in package metadata/documentation.
- Report actual command outcomes, CI status and environmental limitations. A local pass is not evidence that all package workflows or platforms pass.

Canonical references: [package API compatibility governance](../PACKAGE_API_COMPATIBILITY_GOVERNANCE.md), [Flutter SDK compatibility](../FLUTTER_UI_SDK_COMPATIBILITY.md), [secure-storage native harness](../../.github/integration_tests/alhambra_data_secure/).
