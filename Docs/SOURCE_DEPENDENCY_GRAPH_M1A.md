# Source Dependency Graph Automation M1a

Status: **scanner implemented; repository-wide execution and CI evidence remain to be collected** (2026-12-12).

M1 established the package/module inventory and exact Git-blob duplicate candidates. M1a adds a repeatable checkout-backed scanner so consolidation decisions can use source-level evidence rather than folder names or filename similarity.

## Run

From the repository root:

    python3 scripts/architecture/source_dependency_graph.py --json-output build/architecture/source-dependency-graph.json --markdown-output build/architecture/source-dependency-graph.md
    python3 -m unittest discover -s scripts/architecture -p 'test_*.py'

The scanner uses the repository's existing PyYAML dependency and emits deterministic JSON plus a human-readable review report. It records:

- Nested Dart package manifests, package ownership and runtime/dev/override dependency edges (including local path targets).
- Literal import, export, part and URI-form part-of edges.
- Relative-file resolution, in-repository package imports, SDK imports and external package edges.
- Lexical route/provider registration markers by source file.
- SHA-256 exact-content groups for Dart files.

## Evidence and limitations

This is deliberately a lightweight lexical scanner, not a Dart analyzer or complete AST. It does not prove runtime reachability and cannot reliably discover computed imports, reflection, conditional registration semantics, route names held only in strings, generated code absent from the checkout, serialization/persisted-key usage, or all provider/route APIs. Route/provider markers are review hints, not an exhaustive registry.

Treat unresolved relative imports and missing in-repository package files as investigation items. Exact-content groups are candidates only. Manually trace conditional imports, generated sources, route/deep-link names, provider registrations, serialization fields, persisted keys and downstream consumers before moving or deleting code.

The scanner intentionally does not modify or remove source files and does not introduce a new plugin manager or module manifest. It complements the existing package architecture guard; it does not replace Dart/Flutter formatting, analysis, package resolution or tests.

## Acceptance criteria

- A clean checkout produces byte-stable JSON and Markdown for the same source tree.
- Scanner tests cover package ownership, import/export/part edges, missing relative files, route/provider hints, duplicate candidates and ignored generated/build directories.
- Unresolved edges and scanner errors are visible in machine-readable output.
- No source migration is authorized by scanner output alone.
- Follow-up M1b selects one bounded candidate only after manual consumer and compatibility tracing.
