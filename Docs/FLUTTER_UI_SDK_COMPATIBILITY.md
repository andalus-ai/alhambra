# Flutter UI and Adapter SDK Compatibility

## Purpose

This document records executable Flutter compatibility evidence separately
from SDK constraints declared in package manifests. A manifest lower bound is
not proof that dependency resolution, analysis, or tests work on that SDK.

## Current package-level coverage

The Flutter SDK compatibility workflow covers the foundational Flutter
presentation package and the first reusable Flutter-backed adapter group.

| Package | Role | Flutter 3.32.0 | Flutter 3.50.1 | Latest stable |
|---|---|---:|---:|
| `alhambra_ui` | UI foundation | CI job | CI job | CI job |
| `alhambra_data_file_local` | Local filesystem adapter | CI job | CI job | CI job |
| `alhambra_data_prefs` | Shared preferences adapter | CI job | CI job | CI job |
| `alhambra_data_secure` | Secure storage adapter | CI job | CI job | CI job |
| `alhambra_network_connectivity` | Device connectivity adapter | CI job | CI job | CI job |

The workflow is triggered by changes to any of the five package directories,
this document, its native integration strategy, the workflow itself, or
repository agent guidance. Keep these path filters aligned with the matrix:
adding a package to the matrix without adding its directory to both trigger
lists can silently skip validation for package-only changes.

Flutter 3.32.0 is an executable lower-bound candidate, not a claim that
Flutter 3.0.0 is supported. Flutter 3.50.1 is pinned as an explicit stable
release regression target, while the moving `stable` entry checks the newest
stable SDK available when the workflow runs. Each matrix cell validates its
resolved dependency graph on the selected SDK.

Android emulator integration for SharedPreferences and local-file storage runs
on both Flutter 3.50.1 and the moving latest-stable SDK. Flutter 3.32.0 remains
a package-level resolution, analysis and unit-test target; it is not silently
treated as native-device coverage.

For each package and Flutter version, CI performs:

1. Flutter/Dart version reporting.
2. Dependency resolution with `flutter pub get`.
3. Static analysis with `flutter analyze --no-fatal-infos`. Informational
   findings (including upstream SDK deprecation notices) remain visible but
   do not fail the job; analyzer warnings and errors remain fatal.
4. Package tests with `flutter test`.

These jobs prove package-level resolution, analysis, and Dart/Flutter test
behavior only. They do not prove native plugin registration, platform-channel
behavior, OS storage behavior, secure-keystore integration, or actual device
connectivity. See the separate
[Flutter plugin native integration test strategy](FLUTTER_PLUGIN_INTEGRATION_TEST_STRATEGY.md).

## Interpreting results

- A passing Flutter 3.32.0 job is evidence for this package and the resolved
  dependency versions at that workflow run; it is not evidence for every
  package in the repository.
- A passing Flutter 3.50.1 job is evidence for that exact pinned SDK.
- A passing stable job is evidence for the stable Flutter SDK tested at that
  run, not a promise about future stable releases. The workflow reports the
  exact resolved version so moving stable results remain auditable.
- Do not raise or lower declared SDK constraints solely to make a matrix pass.
  Investigate dependency constraints and source compatibility first.
- Record the workflow run and exact bundled Dart version when making a release
  compatibility claim.
- A platform without a device-backed job remains an explicit coverage gap.

## Expansion policy

Expand Flutter coverage package by package after reviewing each manifest,
upstream plugin platform declarations, transitive dependencies, and test
suite. Do not add a platform to a support matrix merely because the Dart
package compiles on it. Native support must be verified against upstream
plugin support and the adapter's own integration tests.

The pure-Dart compatibility evidence is maintained separately in
[Minimum Dart SDK Compatibility](MINIMUM_DART_SDK_COMPATIBILITY.md).
