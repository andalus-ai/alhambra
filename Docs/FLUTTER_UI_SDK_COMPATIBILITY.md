# Flutter UI SDK Compatibility

## Purpose

This document records executable Flutter compatibility evidence separately
from SDK constraints declared in package manifests. A manifest lower bound is
not proof that dependency resolution, analysis, or tests work on that SDK.

## Initial coverage

The Flutter UI SDK Compatibility workflow covers the foundational Flutter
presentation package and the first reusable Flutter-backed adapter group.

| Package | Role | Minimum Flutter job | Stable job |
|---|---|---|---|
| `alhambra_ui` | UI foundation | 3.32.0 | stable |
| `alhambra_data_file_local` | Local filesystem adapter | 3.32.0 | stable |
| `alhambra_data_prefs` | Shared preferences adapter | 3.32.0 | stable |
| `alhambra_data_secure` | Secure storage adapter | 3.32.0 | stable |
| `alhambra_network_connectivity` | Device connectivity adapter | 3.32.0 | stable |

Flutter 3.32.0 is an executable lower-bound candidate, not a claim that
Flutter 3.0.0 is supported. Each matrix cell validates its resolved dependency
graph on the selected SDK.

For each package and Flutter version, CI performs:

1. Flutter/Dart version reporting.
2. Dependency resolution with `flutter pub get`.
3. Static analysis with `flutter analyze --no-fatal-infos`. Informational
   findings (including upstream SDK deprecation notices) remain visible but
   do not fail the job; analyzer warnings and errors remain fatal.
4. Package tests with `flutter test`.

These jobs validate package-level resolution, analysis, and Dart/Flutter tests.
They do not replace native Android, iOS, macOS, Windows, or Linux integration
tests for plugins that bridge platform APIs.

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
