# Package architecture graph sorting fix M31

## Failure

The Package Architecture Guardrails workflow failed in `test_records_manifest_path_and_external_dependency_edges`. The graph contained manifest-derived dependency edges without a `line` field, but the final edge sorter indexed `item["line"]` for every edge and raised `KeyError: 'line'`.

## Fix

- Sort edges using `item.get("line", 0)`; manifest edges sort before source-level edges from the same owner.
- Keep the graph schema unchanged: manifest edges do not represent a source location, so no synthetic line is added.
- Strengthen the existing manifest-edge test to assert the absence of a source line and exercise the combined sort path.
- Document the deterministic ordering contract.

## Validation

The failing test was identified from the GitHub Actions job log. This PR must pass the complete Python architecture-checker suite and package inventory workflow. It does not claim Dart package compilation or analyzer coverage.
