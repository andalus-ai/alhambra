# Minimum Dart SDK Compatibility

## Purpose

This document records executable compatibility evidence separately from the SDK
constraints declared in package manifests. A lower-bound declaration is a
package-maintainer claim; it is not proof that dependency resolution, analysis,
or tests work on that SDK.

## CI coverage

The `Minimum Dart SDK Compatibility` workflow exercises these foundational
pure-Dart packages:

| Package | Declared Dart constraint | Minimum SDK job | Current stable job |
|---|---|---|---|
| `alhambra_core` | `>=3.0.0 <4.0.0` | Dart 3.0.0 | Dart stable |
| `alhambra_data` | `>=3.0.0 <4.0.0` | Dart 3.0.0 | Dart stable |
| `alhambra_network` | `>=3.0.0 <4.0.0` | Dart 3.0.0 | Dart stable |
| `alhambra_identity` | `>=3.0.0 <4.0.0` | Dart 3.0.0 | Dart stable |
| `alhambra_workspace` | `>=3.0.0 <4.0.0` | Dart 3.0.0 | Dart stable |
| `alhambra_intelligence` | `>=3.0.0 <4.0.0` | Dart 3.0.0 | Dart stable |
| `alhambra_services` | `>=3.0.0 <4.0.0` | Dart 3.0.0 | Dart stable |
| `alhambra_api` | `>=3.0.0 <4.0.0` | Dart 3.0.0 | Dart stable |

For every package/SDK pair, CI performs:

1. Dependency resolution with `dart pub get`.
2. Static analysis with `dart analyze`.
3. Package tests with `dart test`.

The package list is intentionally explicit. These packages form a useful
contract/platform layer and their path-dependency graph is exercised through
normal package resolution, but the workflow does not establish compatibility
for packages that are not listed.

## Interpreting results

- A passing Dart 3.0.0 job is evidence for the listed package at its declared
  lower bound, against the dependency versions resolved by that job.
- A passing stable job is evidence for the tested stable SDK at that workflow
  run; it is not a promise about future stable releases.
- A failed job must be investigated before changing a package's declared
  lower bound. Do not silently raise constraints just to make the matrix green.
- Record the workflow run and tested SDK version when making a release
  compatibility claim.
- Manifest inventory remains declarative metadata; this workflow is the
  executable evidence source for the packages it covers.

## Expansion policy

Expand coverage only after reviewing each package's declared SDK range,
dependency constraints, package type, and existing tests. Pure-Dart packages
can use a Dart SDK matrix. Flutter packages require a separate Flutter SDK
matrix and Flutter-specific analysis/tests. Platform-specific application
hosts require their own build/test evidence.

Do not interpret this matrix as repository-wide SDK support.
