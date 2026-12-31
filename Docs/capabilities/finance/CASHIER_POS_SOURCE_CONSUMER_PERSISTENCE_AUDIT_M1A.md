# Legacy Cashier Source, Consumer and Persistence Audit — M1a

Status: **source-level disposition complete for `modules/finance/ky_cashier`; runtime reachability, deployed data and external consumers remain unverified.**

## Scope and evidence

This is the first bounded M1 audit under [Cashier and POS Consolidation M0](CASHIER_POS_CONSOLIDATION_M0.md). It covers only the legacy `ky_cashier` package. It does not audit the separate `modules/finance/cash` tree or approve any source movement.

Evidence sources:

- Main-branch repository tree and package files inspected on 2026-12-31.
- Main-branch Package Architecture Guardrails graph artifact from run [52499983361](https://github.com/andalus-ai/alhambra/actions/runs/52499983361), generated for commit `a994f460e0a09508c984bbc520dff39e392d1ab7`.
- Package boundary checker output from the same run.
- Existing package README and Finance/POS ownership guidance.

The graph is a lexical import/export/part inventory. It does not prove runtime reachability, route activation, external consumption or deployed persistence.

## Inventory

The package contains 17 Dart source files across `lib/` and one starter test. The graph records 170 source edges from the package and no incoming import/export/part edges from other repository files.

| Area | Source evidence | Disposition |
|---|---|---|
| Public package surface | `lib/ky_cashier.dart` exports only a starter `Calculator`; `lib/kays_pos.dart` is an empty library file. | No meaningful supported public API is established. Do not treat the package as a published SDK. |
| POS screens/workflow | `addCategory.dart`, `addEmployee.dart`, `addProduct.dart`, `billing.dart`, `categoryDetails.dart`, `customerDetails.dart`, `employeeDetails.dart`, `menu.dart`, `pos_home.dart`, `productDetails.dart`, `registration.dart`, `reports.dart`, `ticketing.dart`, `ticketing_detail.dart`. | Legacy POS application source. Register, checkout, ticket/order, receipt and employee-facing operations are not Finance domain ownership. |
| Local ticket model | `models/ticket.dart`, `models/ticketJson.dart`. | Legacy operational ticket/receipt shapes, not authoritative financial records. |
| Employee data | `models/Employee.dart`, `models/employeeList.dart`. | Identity/workforce data; must not become Finance-owned employee master data. |
| Persistence | `utils/database_helper.dart`. | Local prototype ticket store; schema and data migration remain unverified. |
| Tests | `test/ky_cashier_test.dart`. | Only tests the starter Calculator. No cashier, persistence, API, money or migration behavior is covered. |

There is no `main.dart` in this package tree. The package root barrel does not export the screen implementation. This is consistent with the README's migration-only classification, but does not prove the source was never embedded or consumed dynamically.

## Dependency and package-integrity findings

The source graph records 170 edges from 17 Dart files. The package's current `pubspec.yaml` declares only Flutter at runtime, while source imports additional packages. The boundary checker reports 41 signatures:

| Missing or inconsistent package reference | Signatures | Finding |
|---|---:|---|
| `http` | 11 | Legacy API client usage is not declared. |
| `intl` | 7 | Date/number formatting usage is not declared. |
| `kays_pos` | 12 | Internal self-imports use `package:kays_pos/...`, while the manifest package name is `ky_cashier`; this is an identity mismatch, not evidence of a separate dependency to add. |
| `sqflite` | 8 | Local SQLite persistence usage is not declared. |
| `mailer` | 2 | Receipt email prototype usage is not declared. |
| `path_provider` | 1 | Application document-directory lookup is not declared. |

Do not repair this by adding all six dependencies. The package is not an independently supported application, its public barrel is a placeholder, and the self-import mismatch must be resolved only if the package is deliberately revived.

## Repository consumer and composition trace

- The lexical graph found **zero inbound import/export/part edges** targeting files under `modules/finance/ky_cashier/`.
- No repository package imports its `ky_cashier` package name through the scanned source graph.
- The internal `package:kays_pos` imports are self-references within this package and should not be counted as downstream consumers.
- The package has no `main.dart`; its root barrel does not expose the UI screens.
- No repository-level route/provider registration into this package was established by this bounded inspection.

These are source-graph findings only. Dynamic route loading, generated registries, out-of-repository applications, deployed copies, forks and external consumers remain **unknown**. Do not delete or move the source based only on the absence of lexical inbound edges.

## Persistence and data compatibility

The inspected `DatabaseHelper` defines the following local SQLite contract:

| Attribute | Observed value |
|---|---|
| Database filename | `tickets2.db` |
| Table | `ticket_table_2` |
| Schema version | `1` |
| Columns | `id`, `productid`, `productname`, `quantity`, `rate`, `subtotal`, `date` |
| Numeric storage | `rate` and `subtotal` are SQLite `REAL`; ticket model uses Dart `double` |
| Scope | No tenant, legal-entity, store or terminal scope appears in the inspected table definition |
| Upgrade handling | No `onUpgrade`/versioned migration path appears in the inspected helper |

Additional observations:

- The helper concatenates the documents-directory path and filename directly. Verify the actual resulting path on supported platforms before relying on it.
- `truncateTicketList()` issues a raw query for a delete and returns a constant zero; its actual mutation/error behavior is not covered by tests.
- The model uses nullable backing fields with non-null getters and serializes monetary-looking values as floating point. Neither behavior is suitable as an authoritative financial contract.
- No backup/restore, encryption, retention, export, deployed database inventory or historical fixture was found in the bounded source inspection.

Treat the database file, table, column names, ticket IDs and serialized ticket fields as potential legacy data contracts until actual consumers and deployed data are ruled out. Do not rename, migrate or delete them in this milestone.

## Security and external integration observations

- Legacy screen source contains fixed external API endpoints and credential-handling code. The package does not demonstrate a host-injected API/authentication boundary.
- Commented prototype receipt-email code contains embedded SMTP credential literals. Treat any still-valid credential as exposed and rotate/revoke it through the owning provider; do not copy it into a replacement implementation.
- Employee response models include a password field. Do not persist or expose raw credentials in a replacement workforce/identity contract.
- The API, receipt email, and remote ticket submission flows are not covered by tests. No claim of authentication, authorization, delivery idempotency, privacy, or settlement correctness is supported.

This audit intentionally does not reproduce secret values or contact external endpoints.

## Ownership decision

Keep the established M0 ownership split:

- Commerce/POS owns registers, terminal and cashier workflows, checkout, tickets/orders, receipt presentation and offline POS operations.
- Product/catalog/customer and workforce/identity data remain with their respective capabilities.
- Finance Treasury/Cash owns financial cash accounts, approved cash movements, balances, variance and reconciliation.
- Billing owns invoice lifecycle; Accounting owns journal and ledger posting.
- A ticket, receipt, POS total or payment callback is not itself an authoritative financial record.

The current `ky_cashier` package is **legacy migration source only**. It is not canonical Finance Cash, not the canonical POS application, and not production-ready. Do not move it wholesale into `modules/commerce/point_of_sales`; harvest only individually reviewed behavior after target contracts and compatibility evidence exist.

## Decision and next gates

1. Keep `modules/finance/ky_cashier` unchanged and explicitly non-production.
2. Do not add missing dependencies, fix self-imports, publish the package or expand its public barrel merely to make the legacy package compile.
3. Trace external consumers, generated route/provider registries and deployed copies before retirement. Record unknowns as unknown.
4. Audit the separate `modules/finance/cash` source and classify it as Treasury/Cash candidate behavior; do not conflate it with POS UI.
5. For any selected migration, inventory database files, backups, ticket IDs, exact serialized payloads, API contracts and receipt behavior; define versioned compatibility readers and rollback before touching persisted data.
6. Any financial values migrated from `double`/SQLite `REAL` require an explicit currency, scale and rounding policy. Ambiguous historical values must be quarantined, not guessed.
7. If no supported or external consumer is found after the full audit, propose retirement in a separate reviewed milestone with an explicit retention decision; this report does not authorize deletion.

## M1a acceptance

- [x] Inventory the legacy package's tracked Dart source and starter tests.
- [x] Record package-boundary findings and distinguish self-import mismatch from missing runtime declarations.
- [x] Trace lexical inbound source edges and state the limits of that evidence.
- [x] Record the local SQLite schema and monetary representation without changing them.
- [x] Confirm semantic ownership against Finance and POS guidance.
- [ ] Verify dynamic/external consumers and deployed data.
- [ ] Complete the separate Finance Treasury/Cash source and persistence audit.
- [ ] Approve a selective migration or retirement plan with compatibility and rollback evidence.
