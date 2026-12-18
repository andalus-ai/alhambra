# Plugin Host Starter Agent Instructions

These rules refine the repository-root `AGENTS.md` for this example host.

## Purpose and ownership
- Keep this example a small, runnable composition root for Alhambra's public plugin API, runtime, host lifecycle and UI shell.
- Demonstrate compiled, trusted plugin registration. Do not add runtime downloading or execution of arbitrary Dart code.
- Keep product-specific domain logic out of the starter; examples should exercise existing contracts rather than introduce parallel registries or lifecycle coordinators.

## Platform boundaries
- Keep the compiled host entry point free of `dart:io` and filesystem assumptions.
- Filesystem discovery is an optional native adapter; Web hosts provide explicit compiled plugin manifests.
- Do not claim native storage durability or browser restart/refresh recovery based only on in-memory tests or a successful Web compilation.
- Keep platform-specific storage and lifecycle adapters behind injected host ports.

## Validation
- Run dependency resolution, analysis and tests from this directory.
- The CI formatting gate checks Dart files changed by the pull request, not the repository's historical formatting debt.
- Web build validation requires the committed `web/` scaffold and must remain a separate job from VM tests.

## Optional Gantt activity reader
- Keep `GanttPlugin.activityReader` optional. Hosts without an activity feed must not provide a fake or empty reader merely to satisfy composition.
- Inject the host's reader only through the public Gantt activity contract and contributed-view ProviderScope.
- The example's reader fake is test-only. Do not add credentials, database logic, cursor signing, tenant claims or authorization logic to this starter fake.
- Production adapters must authorize each page against trusted host identity and prove cursor scope/replay protections with integration tests.
