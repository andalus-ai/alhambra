# ky_accounting

**Status: transitional Flutter Accounting package; not yet a standalone, publishable capability.**

This package currently combines:
- Flutter screens and widgets;
- Riverpod application state and routing integration;
- legacy accounting models and workflows;
- newer exact-money journal/posting contracts and coordinator;
- local persistence adapters that still depend on a host package not declared or vendored here.

The package manifest now declares the direct dependencies used by the current package surface and explicitly prevents accidental publication while the boundary is transitional.

## Intended ownership

Accounting owns chart of accounts, journal lifecycle, ledger posting contracts, general ledger, trial balance, statements and period-close workflows. Commerce, Project, Workforce and Inventory must integrate through explicit source adapters and must not create competing accounting ledgers.

## Dependency direction

The current `ky_accounting` package is a Flutter application/UI package. It is not the Flutter-independent domain core. Exact Money is provided by the separate `ky_money` package. Optional SQLite persistence is provided by `ky_accounting_sqlite`.

The long-term boundary should be:
1. Flutter-independent accounting domain contracts and posting policy;
2. optional persistence adapters such as `ky_accounting_sqlite`;
3. Flutter/Riverpod screens and application composition.

Do not move files or create a second domain implementation until imports, serializers, providers, routes, storage keys and downstream consumers are traced.

## Known unresolved dependency

The legacy local snapshot adapters import `package:kaysir/services/local_database/local_storage_service.dart`. No matching package dependency or in-repository package source was found in the audited Alhambra package boundary. This remains a package-resolution blocker; do not invent a Git/path dependency. The adapters must be migrated to an explicitly injected Alhambra storage port or moved into a separately maintained host integration package after compatibility and consumer review.

## Current direct dependencies

- `crypto`: hashing/fingerprint operations.
- `csv`: CSV report output.
- `flutter_riverpod`: application state/providers.
- `intl`: date/number presentation.
- `ky_money`: shared exact monetary value contract.
- `pdf` and `printing`: PDF report generation and platform share/print.
- `share_plus`: CSV artifact sharing.
- `uuid`: legacy/generated identifiers.

The versions are constrained to the audited package ecosystem and Flutter 3.38.1+; verify resolution and platform compatibility on the repository's Flutter 3.50.1 stable toolchain before merging.

## Validation status

The manifest has not yet been verified with `flutter pub get`, `flutter analyze` or `flutter test` in this environment. The unresolved `kaysir` import is expected to prevent a clean standalone package resolution until its ownership is addressed.

See [M1-T package boundary and dependency audit](../../../Docs/capabilities/finance/M1T_KY_ACCOUNTING_PACKAGE_BOUNDARY.md), [Finance module family](../README.md), and [Finance capability](../../../Docs/capabilities/finance/README.md).
