# Package Architecture Guardrails

Status: implemented as a repository validation script and GitHub Actions workflow.
The checks validate manifest metadata and declared local package dependency edges; they
do not replace Dart analysis, package tests, or source-level import analysis.

## What is checked

- Discovers every pubspec.yaml in the repository, excluding generated/build directories.
- Parses each manifest as YAML and requires a non-empty, unique package name.
- Requires packages under packages/ to use a package name matching their directory.
- Resolves declared local path dependencies and verifies that each target is a discovered package.
- Builds a graph from local path dependencies (including development dependencies) and rejects cycles.
- Prevents alhambra_ui from taking runtime dependencies on optional identity, workspace,
  services, persistence, networking, intelligence, or plugin-host runtime integrations.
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
- This first guardrail does not claim to detect every Dart import/export edge, downstream
  product reference, API break, or source-level dependency inversion. Those require analyzer
  integration and explicit product-package conventions.
- A passing architecture check is not evidence that every package compiles or its tests pass.

The script intentionally reports actionable package and manifest paths. Add new rules only
when the corresponding ownership policy is documented and validated against real package usage.
