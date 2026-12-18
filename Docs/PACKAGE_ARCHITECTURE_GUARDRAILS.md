# Package Architecture Guardrails

Status: implemented as a repository validation script and GitHub Actions workflow.
The checks validate manifest metadata and declared local package dependency edges; they
do not replace Dart analysis or package tests.

## What is checked

- Discovers every pubspec.yaml in the repository, excluding generated/build directories.
- Parses each manifest as YAML and requires a non-empty, unique package name.
- Requires packages under packages/ to use a package name matching their directory.
- Resolves declared local path dependencies and verifies that each target is a discovered package.
- Builds a graph from local path dependencies (including development dependencies) and rejects cycles.
- Prevents alhambra_ui from taking runtime dependencies on optional identity, workspace,
  services, persistence, networking, intelligence, or plugin-host runtime integrations.
- Checks Dart imports and exports under each package's `lib/` against declared runtime dependencies.
- Rejects source imports from downstream product namespaces (Wayang, Andalus, Cifr UI, Iket, Gamelan and Aqli).
- Rejects relative imports that escape a package's `lib/` tree and missing relative export targets.
- Includes unit tests for valid and invalid source-boundary cases.
- Optionally writes a machine-readable package inventory with SDK constraints and local dependency edges.

## Run locally

The script requires Python 3.10+ and PyYAML:

~~~sh
python -m pip install PyYAML==6.0.2
python scripts/architecture/check_packages.py
python scripts/architecture/check_packages.py --json-output build/package-inventory.json
~~~

## CI behavior

.github/workflows/package-architecture.yml runs on pull requests and pushes that touch
package manifests, package/example/host source trees, the checker, or the workflow itself.
It uploads the inventory as a workflow artifact for inspection.

## Deliberate limits

- SDK constraints are reported in the inventory but are not forced to identical values.
  Package-specific lower bounds must be reviewed against source features and dependency support.
- Only declared local path: dependencies are used to build the package graph. Hosted, Git,
  and SDK dependencies are external to this repository graph.
- The UI rule checks runtime dependencies, not dev dependencies.
- The source scanner checks import/export directives in `lib/` trees. It is a focused lexical
  guardrail, not a complete Dart AST or analyzer plugin; unusual generated syntax and directives
  outside package `lib/` trees are not covered.
- Product namespace checks are explicit prefix rules and must be updated when product package
  naming conventions change.
- API compatibility and source-level dependency inversion beyond the checked rules still require
  review and analyzer-backed checks.
- A passing architecture check is not evidence that every package compiles or its tests pass.

The script intentionally reports actionable package and manifest paths. Add new rules only
when the corresponding ownership policy is documented and validated against real package usage.

## Dependency graph ordering

Manifest-derived dependency edges do not have a Dart source line. The graph sorter treats a missing line as zero so manifest and source edges can be sorted together deterministically. The manifest dependency graph test protects this contract. A passing scanner test suite does not replace Dart analyzer or package tests.


## Incremental debt baseline (M32)

The package-boundary checker uses `scripts/architecture/package_architecture_baseline.json`
as a temporary, exact-signature migration baseline. It does not disable any rule:
new issue signatures fail CI, and signatures that disappear must be removed from the
baseline (stale entries fail CI). The baseline is repository-relative and intentionally
does not use broad path wildcards or package-wide exemptions.

Run the normal incremental gate:

~~~sh
python scripts/architecture/check_packages.py
~~~

Run the full zero-debt audit, which currently reports the outstanding repository debt:

~~~sh
python scripts/architecture/check_packages.py --strict
~~~

The baseline records the known state captured from commit
`c23e7379fa87e0d770b62b6c8a24effe7b40da98`. Review and prune entries whenever the
corresponding package is repaired. Do not add signatures to the baseline merely to
silence a new failure; fix the package or document an explicitly approved migration.
The inventory JSON reports issue occurrence and unique-signature counts.

## Root host path dependency policy (M33)

`alhambra/` is a transitional host, not a package registry or a place to declare speculative integrations. A path dependency must resolve to a package manifest inside this repository and must be required by an actual import or generated-code contract in the host. Do not retain references to deleted, planned, sibling-checkout, or machine-specific packages. When a capability is optional, compose it through the existing plugin boundary rather than making the host depend on an unavailable package. Remove the dependency and its exact stale baseline signature together when it is no longer used.
