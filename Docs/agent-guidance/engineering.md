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
