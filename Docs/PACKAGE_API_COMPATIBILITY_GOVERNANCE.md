# Package API and Compatibility Governance

Status: policy proposal for package maintainers. This document defines release and review expectations; it does not certify any package as stable or establish a tested Dart/Flutter support matrix.

## 1. Scope and package release model

Alhambra is a multi-package repository, not one indivisible SDK release. Treat each package as an independently versioned unit unless a future coordinated release explicitly declares a package set.

- The version in each package's pubspec.yaml is the package release version.
- A package may be internal, host-only, example-only, or intended for publication. publish_to: none is an explicit non-publication choice; do not remove it as a cleanup step.
- A repository tag or application version does not automatically imply that every package has been released at that version.
- Cross-package changes must identify the affected package set and the minimum compatible versions required by consumers.
- Do not claim pub.dev readiness merely because a package has a valid manifest.

Before making a package publishable, review its ownership, public exports, README, license, changelog, dependency constraints, platform support, and consumer-facing tests.

## 2. Public API inventory

For Dart packages, treat the following as public API when reachable through a documented library entrypoint:

- declarations exported by a package's public lib/*.dart entrypoints;
- public constructors, methods, fields, getters, setters, enum values and typedefs;
- callback signatures, generic bounds and nullability;
- serialized field names, enum wire values and schema defaults;
- lifecycle ordering, error/failure behavior and documented side-effect semantics.

Files under lib/src/ are implementation details only when they are not re-exported. A symbol's physical location does not make it private if a public entrypoint exports it.

Each reusable package should document:
1. its purpose and owning layer;
2. the intended consumer and public entrypoint(s);
3. supported extension points and explicitly internal areas;
4. compatibility guarantees and known limitations;
5. examples for the primary supported use case.

A source-level export inventory is useful for review, but it is not a semantic API compatibility report. Use Dart analyzer/doc tooling before introducing automated breaking-API enforcement.

## 3. API maturity and release guarantees

Use the maturity labels established in the Foundation Architecture Baseline:

| Maturity | Consumer expectation | Change requirements |
|---|---|---|
| Experimental | No compatibility guarantee | Call out instability; isolate adoption |
| Stabilizing | API is being validated | Prefer additive changes; provide migration notes for meaningful changes |
| Stable | Published compatibility policy applies | Follow SemVer; breaking changes require a major version |
| Deprecated | Replacement is available or planned | Keep migration guidance and a removal target |

Maturity is assigned per API area, not inferred from a package's version. A package may contain stable and experimental surfaces; identify those surfaces explicitly in its README/API docs.

Do not mark an API stable until it has:
- a documented owner and intended consumer;
- stable semantics for inputs, outputs, defaults and failure behavior;
- unit/contract tests for supported behavior;
- compatibility coverage in at least one real consumer or example;
- documented serialization and migration behavior where applicable.

## 4. Versioning policy

Use SemVer for packages that declare a stable public API:

- Major: source-breaking public API changes, removed/deprecated symbols after the announced window, incompatible serialized contract changes, or changed lifecycle/failure semantics that break consumers.
- Minor: backward-compatible public API additions, new optional capabilities, and additive schema fields with safe defaults.
- Patch: backward-compatible fixes, documentation corrections, and internal refactors that preserve observable behavior.

For packages below 1.0.0, communicate breaking changes explicitly in release notes; do not assume that 0.x makes undocumented breakage acceptable.

For packages that are not independently published, still increment versions deliberately when downstream package constraints or host release manifests rely on them. Avoid mechanical version bumps that imply a release that did not occur.

A release PR must state:
- package(s) and old/new versions;
- API maturity of changed surfaces;
- change classification and rationale;
- downstream packages/hosts that must update;
- migration steps and compatibility test results.

## 5. Deprecation and migration

Deprecate before removing a stable public API whenever technically possible.

1. Mark the symbol with Dart's Deprecated annotation and a concise replacement/removal message.
2. Document the replacement and migration example in the package README or migration guide.
3. Preserve behavior during the announced migration window unless a security or data-integrity issue requires an exception.
4. Remove only in a major release for stable APIs, and record the removal in the changelog.
5. Update examples and in-repository consumers in the same change or in a clearly sequenced follow-up.

The default minimum window is one subsequent minor release for stable packages, and at least 90 days for externally consumed stable APIs when release cadence permits. If a package has no regular release cadence, the PR must state a concrete calendar date or coordinated host release. Security and correctness exceptions must explain the risk and provide the safest available migration.

Do not deprecate an API without identifying its replacement or explicitly stating that no replacement is planned.

## 6. Dart and Flutter compatibility claims

Compatibility is package-specific. Do not force every package to use identical SDK lower bounds merely for visual consistency.

Each package maintainer must ensure that:
- the Dart constraint covers language features used by the package;
- the Flutter constraint, where present, covers Flutter APIs used;
- dependency constraints can resolve within the claimed range;
- platform claims match the package's implementation and dependencies;
- examples and host applications use compatible versions of internal packages.

Maintain a compatibility matrix for each release line with these fields:

| Field | Required evidence |
|---|---|
| Package and version | pubspec.yaml and release tag |
| Dart range | Manifest constraint plus minimum-version CI |
| Flutter range | Manifest constraint plus Flutter CI, if applicable |
| Supported platforms | Package documentation and target-specific CI |
| Internal dependency versions | Resolved dependency graph / lockfile |
| Validation | Exact analyzer, test and build jobs with links |

A constraint is a declared compatibility range, not proof that every version in that range works. Mark untested ranges as unverified. Do not publish a repository-wide minimum Dart/Flutter version until a deliberate support decision and CI evidence exist.

## 7. Required CI and release validation

For packages changed by a PR, run the applicable checks:

- dependency resolution using the package's declared minimum supported SDK where practical;
- formatting and static analysis;
- unit and contract tests;
- public consumer/example compilation for public API changes;
- relevant platform builds for platform-specific packages;
- compatibility tests for serialized contracts and lifecycle behavior.

For stable packages, release CI should test the minimum supported SDK and the current supported stable SDK. Flutter packages should test the supported Flutter channel/version range chosen by maintainers. Record unavailable matrix jobs as a release limitation rather than silently omitting them.

Automated API-diff checks are a future enhancement. Until they are implemented and validated, reviewers must inspect public entrypoint exports and consumer call sites manually. Do not describe the current architecture checker as an API compatibility checker.

## 8. Review checklist

Before merging a public API or compatibility change, reviewers should answer:

- [ ] Is the API owned by the correct neutral package?
- [ ] Is the public entrypoint intentional, and are internal symbols kept unexported?
- [ ] Are nullability, defaults, ordering and error semantics explicit?
- [ ] Are serialized names and lifecycle contracts backward compatible?
- [ ] Is the maturity label accurate?
- [ ] Is the version change appropriate for the package's release model?
- [ ] Are deprecations accompanied by a replacement and migration path?
- [ ] Do Dart/Flutter and dependency constraints match tested support?
- [ ] Are affected packages, examples and hosts covered?
- [ ] Are exact validation results and untested ranges stated?

## 9. Current repository limitations

This policy does not claim that the repository currently satisfies every release requirement. The package inventory contains packages with different SDK constraints and release maturity. Changelog coverage is not yet uniform, and a complete tested Dart/Flutter support matrix has not been established.

The architecture guardrail workflow validates selected package structure and dependency boundaries; it does not prove compilation, API stability, platform compatibility or release readiness. Keep these gaps visible and close them incrementally rather than assigning blanket stable status.
