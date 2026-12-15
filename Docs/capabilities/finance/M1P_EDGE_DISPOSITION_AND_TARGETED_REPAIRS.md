# Finance dependency edge disposition and targeted repairs — M1-P

## Purpose

M1-P reviews the generated M1-O source-graph artifact and records a human disposition for Finance-touching ownership edges, optionality findings, unresolved imports and package cycles. It applies only a narrow, evidence-backed adapter import correction. It does not reorganize package trees or infer runtime reachability.

## Evidence and reproducibility

- Source commit audited: `d9af66f75b21ffd6e87f85c6593fd4a3c658ee6f` (M1-O PR head).
- Workflow: Finance dependency graph audit, run `49444949704`, completed successfully.
- Artifact: `finance-dependency-audit` (artifact ID `16835152905`).
- The artifact contains the repository source graph, Finance edge index, ownership/optionality JSON and Markdown, and persistence candidates.
- Scanner tests and graph generation completed successfully for that run.
- The artifact predates the targeted SQLite adapter import correction in this M1-P branch. Re-run CI before treating the unresolved count as the post-fix count.

## M1-O measured results

| Measure | Artifact result | Disposition |
|---|---:|---|
| Finance-touching literal source/manifest edges | 5,755 | Evidence inventory; not a runtime call count. |
| Cross-owner edges across the whole repository | 648 | Repository-wide figure, not Finance-only. |
| Cross-owner edges touching Finance owners | 4 | All four are the expected SQLite adapter → Accounting relationship: one path dependency and three imports in the adapter's conformance test. |
| Project/Commerce → Finance optionality candidates | 0 | No literal candidate detected; dynamic, generated, indirect and external integration remain unproven. |
| Unresolved Finance-touching edges | 63 | Disposed below; includes stale/commented legacy references and two adapter imports corrected in this branch. |
| Resolved path-based package cycles | 0 | No cycle found by the path-based manifest scanner. |

## Edge dispositions

### 1. SQLite adapter → Accounting: legitimate inward dependency; import correction applied

The four cross-owner edges are:

- `ky_accounting_sqlite/pubspec.yaml` → `ky_accounting` path dependency.
- Three imports in `ky_accounting_sqlite/test/sqlite_accounting_posting_unit_of_work_test.dart` that use the public Accounting package API.

This is the intended direction: an optional persistence adapter depends on the Accounting-owned posting contracts; Accounting domain code must not depend on SQLite.

The implementation file `ky_accounting_sqlite/lib/src/sqlite_accounting_posting_unit_of_work.dart` had two unresolved relative imports (`../models/ledger_posting.dart` and `../ports/accounting_posting_transaction.dart`). Those paths do not exist under the adapter package. This branch replaces them with the deliberate public import `package:ky_accounting/ky_accounting.dart`, whose barrel exports the posting model and transaction port. No adapter-to-domain ownership reversal or new dependency was introduced.

**Validation gate:** the Finance dependency workflow and the adapter package tests must pass on this branch. The artifact's pre-fix count of 63 must not be presented as the post-fix count.

### 2. Accounting package unresolved imports: 57 edges, grouped for a separate UI/package-boundary repair

The artifact reports 57 unresolved edges from 31 source files under `modules/finance/ky_accounting/lib/accounting/**`. They cluster around two path families:

- `../../../../widgets/ui/*` (shared visual components such as surfaces, badges, status pills, text clusters, fields and panels).
- `../../../../utils/helper.dart`.

The imports resolve outside the package's `lib/` tree and the computed targets are absent. Sample sources include:

- `accounting/widgets/financial_report_panel_components.dart`
- `accounting/widgets/financial_report_evidence_task_resolution_components.dart`
- `accounting/widgets/accounting_navigation_components.dart`
- `accounting/widgets/reconciliation_detail_components.dart`
- `accounting/widgets/work_queue_saved_view_components.dart`

These are not safe to repair by blindly shortening relative paths: the corresponding targets are not present at the computed package paths, and the canonical replacement APIs have not been established for every imported symbol. Treat this as an Accounting UI extraction/host-integration task. Inventory each symbol, identify the supported Alhambra UI/host API, then migrate imports in cohesive batches with widget tests. Do not copy the old shared widgets into Accounting or add a dependency on the entire Alhambra application merely to silence the scanner.

### 3. Legacy GL sample: four scanner findings are comment false positives

The four unresolved edges under `modules/finance/accounting/gl/gl_table_ver_1.dart` come from illustrative/commented import snippets in a legacy, monolithic sample file. They are not active Dart imports. The file also contains seeded demo transactions and floating-point amounts; it must not be treated as authoritative General Ledger state.

Disposition: do not create missing `models/transaction.dart`, `providers/ledger_provider.dart` or `widgets/add_transaction_dialog.dart` files to satisfy these findings. A follow-up scanner improvement should ignore Dart line and block comments before recognizing import directives, with regression fixtures proving that active imports remain detected. Keep the legacy sample isolated from authoritative posting/reporting paths.

### 4. Finance SQLite adapter unresolved imports: two edges corrected in this branch

The two findings in `sqlite_accounting_posting_unit_of_work.dart` were invalid relative paths to Accounting-owned types. They are now imported through `package:ky_accounting/ky_accounting.dart`. The adapter remains optional and continues to depend inward on Accounting contracts. No package manifest change was needed.

### 5. Optionality: zero literal Project/Commerce → Finance candidates

No literal source reference matching the audit's Project/Commerce-to-Finance rule was detected. This supports the existing architectural policy that Finance is not a required dependency for Project-only, Commerce-only or POS-only compositions, but it does not prove the absence of:

- host-level service registration or plugin capability declarations;
- generated code, conditional imports or runtime reflection;
- string-based routes/provider registries;
- persistence adapters or external downstream consumers.

Continue to keep Finance optional and review these integration surfaces during product-profile composition tests. Do not add a Finance dependency to Project or Commerce to share Money; use the small shared `ky_money` contract.

### 6. Package cycles: none detected

The resolved path-based pubspec graph contains no package dependency cycles. This does not cover dynamic runtime cycles or dependencies outside the repository. Preserve the one-way adapter-to-domain direction and avoid sibling private imports.

## Capability ownership and consolidation disposition

The graph does not justify a bulk package merge. Keep these boundaries:

- `ky_money`: small exact-money primitive; no Flutter, provider, network, FX-provider or ledger policy.
- `ky_accounting`: journal, posting, ledger, accounting policy and period controls. It remains a consolidation candidate with a large mixed UI/source tree; split domain contracts from UI incrementally.
- `ky_accounting_sqlite`: optional persistence adapter implementing Accounting-owned ports.
- `ky_billing`: Billing document lifecycle and invoice domain. Its current package shell/manifest and imported host/UI dependencies need separate repair before publication.
- `ky_financial_core`: mixed legacy Finance source (AP/AR, invoice, journal, payment, bank, budget, tax and presentation-like code); it is not a shared foundation and should not become a dependency magnet.
- `ky_currency`: legacy currency/FX/UI/network area; separate currency reference data and FX quote/conversion contracts from Money semantics.
- `accounting/`, `cash/`, `financial_closing/`, `ewallet/`, `inventory/`: legacy source areas requiring capability-specific migration. Inventory/Supply Chain owns stock and movements, not Finance.

Potential overlap among Billing, Accounting and `ky_financial_core` is a semantic ownership question, not a graph-cycle problem. Assign each invoice, receivable/payable, payment evidence, bank, tax and reporting record one authoritative owner before extracting or deleting code. Use versioned public contracts, immutable DTOs, ports, events and read models at capability boundaries.

## CI status and unrelated guardrail failure

For the audited M1-O head:

- Finance dependency graph audit completed successfully, including scanner tests, repository graph generation, Finance edge indexing, derived ownership/optionality report and artifact upload.
- Package Architecture Guardrails scanner tests passed, but its separate repository-wide package inventory/boundary validation failed on undeclared imports and package-boundary violations in Project, Survey, FNB and Security packages. This failure is outside the Finance audit workflow and is not evidence that Finance edge disposition failed.
- This M1-P change requires a fresh Finance audit run and package tests after the import correction. No passing result is claimed until those runs complete.

## Follow-up sequence

1. Validate the corrected SQLite adapter imports and tests; regenerate the Finance artifact and confirm the two adapter unresolved edges disappear.
2. Add comment-aware Dart directive parsing to the shared source scanner, with line-comment, block-comment and active-directive fixtures. Re-run both Finance and repository-wide scanner suites.
3. Repair the 57 Accounting UI imports only after mapping every imported symbol to an approved Alhambra UI/host contract. Keep the work separate from domain extraction.
4. Trace generated registrations, host composition and product-profile tests to strengthen the zero-candidate optionality evidence.
5. Continue capability-by-capability Billing, Accounting, Currency, Treasury, Closing, Wallet and Inventory migrations. Do not mass-move or delete source paths until imports, routes, providers, persistence, backups and external consumers are accounted for.

## Safety

No persisted schema, stored key, route, provider, ledger format or public Accounting domain contract is changed by the targeted import correction. No legacy source is moved or deleted. The SQLite adapter remains optional; its database durability, encryption, backup/restore and production-host integration require their own conformance evidence.
