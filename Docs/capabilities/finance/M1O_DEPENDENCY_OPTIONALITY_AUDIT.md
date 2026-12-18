# Finance dependency and optionality audit — M1-O

## Purpose

M1-O adds a policy/reporting layer over Alhambra's existing repository-wide Dart source dependency graph. It does not introduce a second scanner, move source paths or automatically reject every legacy edge.

The audit makes four review surfaces explicit:

1. All literal import/export/part and path-based `pubspec` edges that touch Finance.
2. Cross-owner edges between independently owned packages/modules.
3. Project and Commerce source references into Finance, which may violate optional composition if they make Finance mandatory.
4. Resolved path-based package dependency cycles.

## Implementation

- Existing scanner: `scripts/architecture/source_dependency_graph.py`.
- New derived audit: `scripts/architecture/finance_dependency_audit.py`.
- Tests: `scripts/architecture/test_finance_dependency_audit.py`.
- CI: `.github/workflows/finance-dependency-audit.yml`.

The workflow now publishes:
- `source-dependency-graph.json` and `.md`: repository-wide literal source graph.
- `finance-dependency-edges.json`: all edges touching Finance.
- `finance-persistence-candidates.json`: lexical persistence/serialization candidates.
- `finance-ownership-optionality.json` and `.md`: Finance ownership, optionality and package-cycle report.

The JSON report retains source/target owner and path context, original URI, directive, line and resolution status. The Markdown report summarizes optionality candidates, unresolved Finance edges, package cycles and edge counts by owner.

## Policy interpretation

- `modules/project/**` and `modules/commerce/**` references into `modules/finance/**` are reported as **optionality candidates**, not automatically as defects. An explicit host adapter or optional integration may be legitimate; a required dependency in a Project-only or Commerce-only product is not.
- Finance-to-Finance cross-owner edges are reviewable ownership/dependency evidence. They are not inherently wrong, but sibling private imports and mutual package dependencies should be replaced by public contracts, immutable DTOs, ports, events or host composition.
- Resolved path `pubspec` cycles are reported. External dependency relationships and dynamic runtime cycles are outside this cycle detector.
- Unresolved Finance edges need individual disposition. Do not guess a missing file, package or dependency to silence a finding.
- A zero-count result is not proof of no dynamic imports, runtime registration, generated references or downstream consumers.

## Validation

Unit tests cover:
- Project and Commerce optionality candidates.
- Finance-touching unresolved imports and owner counts.
- Package dependency cycle detection.
- Markdown report output and scanner limitations.

The M1-O PR-head Finance dependency graph audit completed successfully on commit `d9af66f75b21ffd6e87f85c6593fd4a3c658ee6f` (workflow run `49444949704`): the complete architecture scanner suite passed (**20 tests**), repository-wide graph generation completed, the Finance edge index and ownership/optionality reports were generated, and the audit artifact was uploaded (artifact ID `16835152905`). The separate Package Architecture Guardrails workflow failed at repository-wide package inventory/boundary validation because of undeclared imports and package-boundary violations across Project, Survey, FNB and Security; its scanner tests passed. These findings are separate from the Finance audit and are not silently treated as Finance defects. See [M1-P edge disposition and targeted repairs](M1P_EDGE_DISPOSITION_AND_TARGETED_REPAIRS.md) for the artifact review.

## Limitations and migration gate

The scanner is a literal URI/manifest scanner, not a Dart AST, compiler, runtime call graph or semantic ownership engine. It does not prove that a source edge is reachable at runtime.

Manual review remains required for:
- Conditional imports, generated sources, reflection and dynamic registration.
- String-based routes, deep links and provider registries.
- Persisted JSON, database schemas, Hive/ObjectBox/SQLite/preferences keys, backups and migration behavior.
- External downstream packages and consumers outside the repository.
- Semantic equivalence, domain ownership and whether an integration is truly optional.

Do not mass-move, rename or delete Accounting, Billing, Currency, Treasury, Wallet, Closing or Inventory sources based on this report alone. First review the generated artifacts, classify every Finance-touching edge, inspect persistence and compatibility, and record the disposition with the owning capability.
