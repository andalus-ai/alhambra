# Plugin host Web scaffold and focused CI formatting M23

## Status

M23 establishes a real Flutter Web build entry point for the compiled plugin host starter and makes its formatting gate attributable to the current change set. It does not claim that every transitive package or every runtime feature is Web-compatible.

## Changes

- Add the minimal Flutter Web `web/index.html` bootstrap entry point.
- Keep the starter's public entry point platform-neutral; compiled plugin manifests remain explicitly registered by the trusted host.
- Replace package-wide formatting checks in the starter/runtime workflows with checks over Dart files changed by the pull request within those package boundaries.
- Preserve analysis and test steps as independent gates. A formatting failure must not mask analysis, test or Web build results.

## CI interpretation

- A successful `flutter build web --release` proves that the current starter dependency graph compiles for the Web target at that CI revision. It does not prove browser refresh recovery, persistence durability, camera/device support, or production hosting configuration.
- VM tests do not prove browser or native platform behavior.
- Changed-file formatting prevents unrelated historical formatting debt from blocking a focused change. It does not replace a separately planned repository-wide formatting migration.
- Package architecture validation remains a separate gate. Existing import/dependency violations must be triaged and resolved at their owning package boundaries; this milestone does not suppress or reclassify them.

## Follow-up acceptance

1. Run the starter Web release build and fix any actual transitive platform compilation errors at the owning package.
2. Keep runtime and starter analysis/tests green independently.
3. Add browser lifecycle tests before claiming route refresh/restart restoration.
4. Add real device-backed storage tests before claiming native persistence guarantees.
