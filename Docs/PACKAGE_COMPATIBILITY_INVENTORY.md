# Package Compatibility Inventory

Status: generated declared-metadata inventory. This is not a tested SDK support matrix.

## Purpose

Alhambra contains independently versioned Dart and Flutter packages, an application host, and examples. Their SDK constraints and publication intent must be visible without forcing every package onto one SDK floor.

The compatibility inventory generator reads every discovered pubspec.yaml and records:

- package name, kind and manifest path;
- declared package version;
- declared Dart SDK constraint;
- declared Flutter SDK constraint, when present;
- publish_to metadata (or the Dart default when omitted).

It produces JSON and Markdown reports. CI uploads both as the alhambra-package-compatibility-inventory artifact.

## Run locally

From the repository root:

~~~sh
python -m pip install PyYAML==6.0.2
python -m unittest discover -s scripts/architecture -p 'test_package_compatibility_inventory.py' -v
python scripts/architecture/package_compatibility_inventory.py \
  --json-output build/package-compatibility-inventory.json \
  --markdown-output build/package-compatibility-inventory.md
~~~

## Interpret the report correctly

A pubspec constraint is a declared range, not proof that every version in that range works. In particular:

- A Dart SDK constraint does not prove dependency resolution, analysis, compilation or test success at its lower bound.
- A Flutter SDK constraint does not prove widget or platform compatibility.
- A missing constraint is reported as not-declared; the generator does not invent one.
- publish_to metadata describes publication intent, not package readiness or release history.
- Supported operating systems and architectures are not inferred from package names or dependencies.
- The report deliberately marks tested compatibility as not established by pubspec.yaml.

## Next evidence step

A tested compatibility matrix requires explicit CI jobs. For each package or intentionally grouped package family, record:

1. the minimum Dart/Flutter versions selected for support;
2. dependency resolution at those versions;
3. analyzer and test results;
4. relevant platform build results;
5. exact workflow run links and package revision.

Do not label an SDK range tested until those jobs actually run. Add minimum-version jobs incrementally after package families and their real dependency constraints are reviewed.

## Boundaries

This generator is independent of the package architecture guardrail. It must still produce an inventory when the separate architecture checker reports findings, so compatibility visibility is not hidden by unrelated repository validation failures. It does not modify package manifests or enforce identical constraints.
