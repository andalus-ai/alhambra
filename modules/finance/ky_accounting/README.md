# ky_accounting

**Status: transitional Alhambra Accounting package; product-neutral capability boundary under consolidation.**

This package currently combines Flutter screens/widgets, Riverpod application state, legacy accounting workflows, exact-money posting contracts and repository implementations. Its dependencies are declared directly, but the package is not independently deployable until the host storage adapters are composed and the remaining consumer/test boundary is verified.

## Intended ownership

Accounting owns chart of accounts, journal lifecycle, ledger posting contracts, general ledger, trial balance, statements and period-close workflows. Commerce, Project, Workforce and Inventory integrate through explicit source adapters and must not create competing accounting ledgers.

## Package composition

- **Domain contracts:** exact Money and Accounting posting contracts; keep Flutter-independent where possible.
- **Persistence adapters:** optional host-owned implementations of Finance storage ports. SQLite remains a separate optional adapter.
- **Application/UI:** Flutter screens, Riverpod providers, navigation and export/share integrations.
- **Host integration:** trusted tenant/legal-entity context, authorization, key management, storage selection and migration composition.

The `ky_accounting.dart` barrel exposes domain contracts. The `ky_accounting_flutter.dart` barrel exposes Flutter host-composition providers separately.

## Storage injection

The Accounting package no longer imports the Kaysir local database service. The host must override:
- `financeSnapshotStorageProvider` for the seven non-ledger application snapshots;
- `postedLedgerSnapshotStoreProvider` with a reviewed Finance persistence adapter.

Both providers fail closed by default. The non-ledger snapshot store must be bound to trusted tenant and legal-entity context. The posted-ledger store must not use a global preference key or generic non-transactional key/value storage.

The existing logical snapshot keys and serialized payload shapes are retained. A host-specific compatibility adapter must implement the legacy reader and verify/import historical data before changing physical storage. This package does not claim existing user data has been migrated.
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

Legacy local snapshot adapters still import a product-specific storage service (`package:kaysir/services/local_database/local_storage_service.dart`). That is an invalid dependency for a reusable Alhambra capability and a package-resolution blocker. Do not restore that dependency or introduce another product-specific storage import. Replace these adapters with explicit, host-injected Alhambra storage ports; keep legacy decoding/migration in an optional compatibility adapter outside the accounting domain.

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

The posting coordinator and repositories do not by themselves prove durable atomic posting, idempotency, authorization, period locking, audit/outbox persistence or concurrency safety. Journal amount precision and exact-money adoption remain separate migration gates.

Do not treat internal file paths as a supported public API. Do not publish this transitional package until host composition, package resolution, tests and persistence migration evidence are complete.

See [Finance module family](../README.md), [Finance capability](../../../Docs/capabilities/finance/README.md), [M1-U host-injected storage](../../../Docs/capabilities/finance/M1U_HOST_INJECTED_SNAPSHOT_STORAGE.md) and [M0 consolidation baseline](../../../Docs/FINANCE_MODULE_CONSOLIDATION_M0.md).
## Validation status

The manifest has not yet been verified with `flutter pub get`, `flutter analyze` or `flutter test` in this environment. The unresolved product-specific storage import is expected to prevent clean standalone package resolution until the adapter boundary is repaired.

See [M1-T package boundary and dependency audit](../../../Docs/capabilities/finance/M1T_KY_ACCOUNTING_PACKAGE_BOUNDARY.md), [Finance module family](../README.md), and [Finance capability](../../../Docs/capabilities/finance/README.md).


## Product-neutral ownership and naming migration

The historical `ky_` package prefix is a compatibility-era name, not a domain or product identity. It must not define Accounting's long-term public identity.

- Canonical ownership is Alhambra Finance / Accounting. No Kaysir application, database, UI, route, provider or lifecycle is a dependency of the capability.
- Keep `ky_accounting` and `ky_accounting_sqlite` as transitional compatibility package paths until repository-wide imports, manifests, generated files, tests, persisted formats and downstream consumers have been inventoried.
- The intended neutral package identities are `alhambra_accounting` for the reusable Accounting domain/application contracts and `alhambra_accounting_sqlite` for the optional SQLite adapter. A separate Flutter presentation/composition package may be retained only if consumer evidence justifies it.
- Do not perform a blind directory rename. Introduce neutral packages as additive forwarding/migration surfaces, migrate consumers, verify serialization and plugin composition, then deprecate and retire legacy paths in a separately reviewed change.
- Product integrations must depend on Accounting's public contracts and provide their own host composition. No product-specific persistence implementation belongs inside the Accounting domain package.
