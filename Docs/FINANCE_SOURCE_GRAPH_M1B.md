# Finance Source Dependency Graph Audit (M1-B)

**Status:** CI evidence-generation workflow added. The repository-wide graph has not yet been generated in this environment; the first successful workflow run is required to attach the actual edge inventory to a review.

## Why this milestone exists

The M1 consumer audit established concrete Finance package and selected host/consumer risks, but it did not prove a complete import/reference graph. GitHub code search was incomplete, and this execution environment did not provide a local repository checkout. This milestone makes the repository's existing lexical scanner run in CI and retains the generated evidence as a downloadable workflow artifact.

## Existing scanner reused

The workflow deliberately reuses `scripts/architecture/source_dependency_graph.py` and its unit tests rather than introducing another parser or dependency-graph implementation.

On pull requests touching Finance sources, architecture scanners, Finance milestone documents, or this workflow, it:

1. Installs the scanner's declared Python dependency (`pyyaml`).
2. Runs `scripts/architecture/test_*.py`.
3. Scans all Dart files and package manifests in the repository.
4. Filters a Finance-focused edge index containing every literal import/export/part or pubspec edge that originates from or targets a node under `modules/finance/`.
5. Uploads the full graph, Markdown summary and Finance edge index as the `finance-dependency-audit` artifact.

The JSON edge index retains the scanner's source/target, directive, URI and resolution status. It is suitable for deterministic review and subsequent diffing.

## Important scanner limits

This is not a Dart AST, compiler, runtime call graph or persisted-data migration inventory.

Manual review is still required for:

- conditional imports, generated sources and build-time code generation;
- dynamic imports, reflection, string-based route names and provider registries;
- database schemas, ObjectBox/Hive/SQLite/SharedPreferences keys and serialized payloads;
- local data migration, exports/backups and external downstream packages;
- semantic ownership and runtime reachability.

A resolved URI does not prove runtime use. An unresolved edge is a review candidate, not automatically a defect. Exact-content duplicates are candidates only and never authorize deletion.

## M1-B acceptance gate

Do not begin destructive Finance consolidation until:

- [ ] The workflow completes successfully on the current Finance audit branch.
- [ ] The scanner unit tests pass.
- [ ] The generated Finance edge artifact has been reviewed for imports, exports, parts and package dependencies.
- [ ] All unresolved Finance-touching edges have a disposition.
- [ ] Route/provider/generated-code and persisted-data inventories are reviewed separately.
- [ ] Public API, downstream package and migration compatibility are documented.
- [ ] Formatter, analyzer and package tests are run in a checkout with the supported Flutter/Dart SDK.

## Output artifacts

- `source-dependency-graph.json`: repository-wide lexical graph.
- `source-dependency-graph.md`: human-readable repository-wide scanner summary.
- `finance-dependency-edges.json`: Finance-focused edge index and scanner limitations.

The workflow retains artifacts for 30 days. A successful CI run is evidence that the scanner executed; it is not proof that the Finance source migration is safe.
