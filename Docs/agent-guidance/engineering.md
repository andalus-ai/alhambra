# Engineering, testing and validation guidance

## Before editing

Inspect the target package's `pubspec.yaml`, README, public exports, neighboring implementation, tests and consumers. Read root and nearest local `AGENTS.md` files. Do not assume a directory name proves current status.

Keep changes scoped to the owning package/capability. Do not add foundational dependencies when an injected interface, DTO or callback suffices. Keep dependencies acyclic.

## Dart and Flutter implementation

- Follow the repository's configured formatter, analyzer and SDK constraints; do not silently raise minimum SDK requirements.
- Keep public APIs additive and source-compatible where practical. Document breaking changes and migration paths.
- Keep UI presentation-only and separate from domain/application logic. UI components consume explicit inputs and callbacks; do not hide business rules, authorization or persistence in widgets.
- Keep atomic primitives small and reusable; compose them into domain-near composite components. A composite may specialize presentation but must not duplicate domain policy.
- Keep state ownership explicit. Avoid global mutable state and service locators in reusable packages.
- Keep generated code generated. Update source inputs and run the owning generator; never hand-edit generated output.
- Avoid broad formatting or unrelated refactors in a focused change.

## Testing requirements

Test the changed contract at the layer that owns it. A package test does not prove a host integration or platform adapter works.

- Add unit tests for domain rules, codecs, state transitions and pure contracts.
- Add widget tests for rendering, interaction, accessibility, responsive behavior and localization.
- Add package integration tests for adapters, lifecycle, composition and resource disposal.
- Add host integration tests for routing, trusted scope, persistence composition and cross-package wiring.
- Add real device/browser integration tests for platform claims such as secure storage, native SQLite, preferences durability, restart recovery and browser refresh behavior.
- Add compatibility/golden fixtures before changing serialized formats or recovery semantics. Test both current writes and legacy decoding.
- For plugin lifecycle changes test invalid metadata/dependencies, duplicate activation, partial-failure cleanup, deactivation, stale callbacks and idempotent disposal.
- For stateful async flows test races, stale completions, cancellation, ordering and recovery.
- Test responsive behavior from mobile first, then desktop and web. Do not infer platform support from a successful Dart VM test.

## Architecture scanner

The package boundary checker must identify actual top-level Dart import/export directives, not directive-like text in comments or string literals. Dart block comments can nest; lexer changes must consume the full outer comment.

Keep regression fixtures for nested block comments, line comments, escaped/triple-quoted strings and conditional import/export URIs. Do not silence boundary failures with blanket dependency additions or weaken scanner rules to make CI green.

## Validation workflow

1. Identify the owning workspace/package and supported SDK.
2. Format only changed Dart files.
3. Run the owning package analyzer.
4. Run focused unit/widget/integration tests.
5. Run relevant architecture/dependency checks.
6. Run host/device/browser checks for any claimed platform behavior.
7. Inspect the final diff, generated files, public exports and affected inbound references.
8. Record exact commands and outcomes in the PR.

Report unavailable checks and environment limitations honestly. Never imply queued CI is passing or claim device durability from mocks.

Canonical references: [package architecture guardrails](../PACKAGE_ARCHITECTURE_GUARDRAILS.md), [Flutter plugin integration test strategy](../FLUTTER_PLUGIN_INTEGRATION_TEST_STRATEGY.md), [Flutter SDK compatibility](../FLUTTER_UI_SDK_COMPATIBILITY.md), [minimum Dart SDK compatibility](../MINIMUM_DART_SDK_COMPATIBILITY.md).


## Dart and Flutter conventions

- Follow `dart format` and the package's lint configuration.
- Prefer sound null safety, immutable value objects, final fields and explicit interfaces.
- Use descriptive names and small methods with clear side-effect boundaries.
- Keep widget build methods declarative; put orchestration and persistence in controllers/services.
- Inject clocks, ID factories, stores, publishers and external services for deterministic tests.
- Avoid global mutable state, hidden service locators and speculative abstractions.
- Keep comments focused on invariants, safety constraints and non-obvious decisions.

## Behavior-focused test matrix

Tests verify behavior and contracts, not merely implementation details.

- **UI:** rendering, constraints, accessibility labels, empty/loading/error states and callbacks.
- **Layouts:** required/preferred capabilities, deterministic ranking and no-compatible-layout behavior.
- **Plugin loading:** independent failures, rollback, structured reporting and no product registration.
- **Lifecycle:** success, failure, partial side effects, compensation, checkpoint write failure and stale requests.
- **Negotiation:** version compatibility, required/optional requirements and deterministic provider selection.
- **Persistence:** duplicate IDs, revision conflicts, stale writes and concurrent workers.
- **Outbox:** atomic completion/enqueue, duplicate events, lease expiry/reclaim, stale-token rejection, bounded attempts, dead letters and publish-success/ack-failure redelivery.

## Flutter platform adapter testing

- Every Flutter plugin adapter has unit tests for its own mapping, validation, error translation and resource lifecycle. A type-only assertion or test of an in-memory fallback does not prove the platform adapter works.
- Prefer injecting a narrow plugin port or using the plugin's supported platform-interface test seam. Unit tests must not depend on a developer's physical device or live network.
- Where a package invokes native platform APIs, add device/emulator integration coverage for each platform the package claims to support. Exercise real plugin registration and the platform channel, not only a mocked MethodChannel.
- Keep native integration tests separate from fast package unit tests. Use deterministic setup/cleanup, isolated app data, bounded timeouts and explicit platform capability checks.
- Connectivity tests control the platform/plugin event source and do not depend on public internet availability. File and preference tests verify persistence through the real platform implementation. Secure-storage tests verify round-trip and deletion without printing or asserting on secret values in logs.
- Record platform, OS/runner, Flutter and Dart versions in compatibility evidence. A missing runner or unsupported upstream plugin platform is a coverage gap, not a pass.
- Keep reusable adapter packages free of generated host boilerplate solely for CI. Place device-backed test sources under `.github/integration_tests/<package>/` and generate temporary host projects in the runner when a committed example host is not a product goal. Keep the test host dependency graph explicit and pin upstream plugin versions when the compatibility claim depends on a particular implementation.
- Use fake clocks and deterministic IDs instead of sleeps. Do not use real network services in unit tests.
- In-memory fakes cannot prove database transaction or cross-process locking semantics; add adapter integration tests for those guarantees.

## Architecture audit tooling

- The package boundary checker identifies actual top-level Dart import/export directives, not directive-like text in comments or string literals. Dart block comments can nest; lexer changes must consume the full outer comment.
- Keep regression fixtures for nested block comments, line comments, escaped/triple-quoted strings and conditional import/export URIs.
- Do not silence package-boundary failures with blanket dependency additions or by excluding legacy package trees without an explicit, reviewed ownership/readiness policy.
- For module consolidation audits, run `python3 scripts/architecture/source_dependency_graph.py` and retain JSON/Markdown output when a review artifact is useful.
- Treat the source dependency graph scanner as a lexical inventory only. Manually verify conditional imports, generated sources, dynamic route/provider registration, serialization, persisted keys and downstream consumers. Scanner output and exact-content hashes never authorize source deletion or establish semantic equivalence.
- Run scanner unit tests with `python3 -m unittest discover -s scripts/architecture -p 'test_*.py'`; report actual results and environment limitations.

## Documentation and PR evidence

Distinguish implemented and tested behavior, implemented but unvalidated behavior, proposed work and deprecated behavior. For each public contract explain purpose, ownership, inputs/outputs, lifecycle, failure modes, compatibility and security considerations.

Avoid claims such as durable, atomic, exactly once, secure or production ready without stating concrete conditions and adapter guarantees. Use relative links and update the Docs index.

A PR should include problem/motivation, scope/non-goals, architecture/API decisions, compatibility and migration impact, failure/recovery/security considerations, exact validation results, documentation updates and intentionally deferred work. Keep unrelated refactors separate.
