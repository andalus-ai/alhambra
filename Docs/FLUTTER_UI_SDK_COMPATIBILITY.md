# Flutter UI SDK Compatibility

## Purpose

This document records executable Flutter compatibility evidence separately
from SDK constraints declared in package manifests. A manifest lower bound is
not proof that dependency resolution, analysis, or tests work on that SDK.

## Initial coverage

The `Flutter UI SDK Compatibility` workflow initially covers only
`alhambra_ui`, the foundational Flutter presentation package.

| Package | Declared Dart constraint | Declared Flutter constraint | Minimum Flutter job | Current stable job |
|---|---|---|---|---|
| `alhambra_ui` | `>=3.0.0 <4.0.0` | `>=3.0.0` | Flutter 3.32.0 (bundled Dart 3.8.0) | Flutter stable |

Flutter 3.32.0 is selected as the initial executable lower-bound candidate
because the package's development dependency on `flutter_lints ^6.0.0`
requires a newer Dart SDK than the package's broad Dart 3.0.0 declaration.
The workflow validates the actual resolved dependency graph rather than
treating the manifest's Flutter lower bound as tested support.

For each Flutter version, CI performs:

1. Flutter/Dart version reporting.
2. Dependency resolution with `flutter pub get`.
3. Static analysis with `flutter analyze`.
4. Package tests with `flutter test`.

## Interpreting results

- A passing Flutter 3.32.0 job is evidence for this package and the resolved
  dependency versions at that workflow run; it is not evidence for every
  package in the repository.
- A passing stable job is evidence for the stable Flutter SDK tested at that
  run, not a promise about future stable releases.
- Do not raise or lower declared SDK constraints solely to make a matrix pass.
  Investigate dependency constraints and source compatibility first.
- Record the workflow run and exact bundled Dart version when making a release
  compatibility claim.

## Expansion policy

Expand Flutter coverage package by package after reviewing each manifest,
platform requirements, transitive dependencies, and test suite. Flutter
plugins and application hosts may require platform-specific jobs and should
not be inferred compatible from this UI package matrix.

The pure-Dart compatibility evidence is maintained separately in
[Minimum Dart SDK Compatibility](MINIMUM_DART_SDK_COMPATIBILITY.md).
